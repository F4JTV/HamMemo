// SPDX-License-Identifier: GPL-3.0-or-later
// Regular updates rather than requestUpdate(): on Android, a single request with every positioning
// method waits for both the satellites and the network, or for its timeout, before it gives
// anything (Qt Positioning 6.11, QGeoPositionInfoSourceAndroid::processSinglePositionUpdate).
// Indoors that is the whole timeout, often with no position at the end of it.
#include "Gps.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QtGlobal>

#include <cmath>
#include <limits>

#ifdef HAMMEMO_POSITIONING
#include <QGeoPositionInfoSource>
#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)        // QT_CONFIG(permissions) is unknown before
#if QT_CONFIG(permissions)
#include <QPermissions>
#define HAMMEMO_PERMISSIONS
#endif
#endif
#endif

namespace {
constexpr double kGoodEnough = 20;             // metres: the search stops there
constexpr int kLimit = 2 * 60 * 1000;          // a cold start of the satellite receiver takes up to that
constexpr qint64 kOldest = 10 * 60;            // seconds: an older last known position is not shown
}

Gps::Gps(QObject *parent) : QObject(parent)
{
    m_limit.setSingleShot(true);
    m_limit.setInterval(kLimit);
    connect(&m_limit, &QTimer::timeout, this, [this] {
        if (m_found)
            finish();
        else
            fail(tr("Pas de position au bout de deux minutes : essayez à découvert, ou activez la localisation "
                    "par le Wi-Fi et le réseau mobile"));
    });
}

bool Gps::available() const
{
#ifdef HAMMEMO_POSITIONING
    return !QGeoPositionInfoSource::availableSources().isEmpty();
#else
    return false;
#endif
}

void Gps::locate()
{
    if (m_busy)
        return;
#ifdef HAMMEMO_POSITIONING
    setBusy(true);
    setStatus(tr("Autorisation…"));
#ifdef HAMMEMO_PERMISSIONS
    QLocationPermission precise;
    precise.setAccuracy(QLocationPermission::Precise);
    precise.setAvailability(QLocationPermission::WhenInUse);
    if (qApp->checkPermission(precise) != Qt::PermissionStatus::Granted) {
        // Asked each time it is missing: Android shows its question again unless the user ticked
        // "don't ask again", and answers at once otherwise.
        qApp->requestPermission(precise, this, [this](const QPermission &answer) {
            QLocationPermission approximate;
            approximate.setAccuracy(QLocationPermission::Approximate);
            approximate.setAvailability(QLocationPermission::WhenInUse);
            // "Approximate" in the Android question refuses the precise position only.
            if (answer.status() == Qt::PermissionStatus::Granted
                || qApp->checkPermission(approximate) == Qt::PermissionStatus::Granted)
                start();
            else
                fail(tr("Accès à la position refusé : autorisez-le dans les réglages de l'appareil, "
                        "Applications, HamMemo, Autorisations"));
        });
        return;
    }
#endif
    start();
#else
    emit failed(tr("Cette version n'a pas accès à la position"));
#endif
}

void Gps::stop()
{
    if (m_busy)
        finish();
}

void Gps::useSource(QGeoPositionInfoSource *source)
{
    m_source = source;
    m_connected = false;
}

void Gps::start()
{
#ifdef HAMMEMO_POSITIONING
    if (!m_busy)
        return;                                      // stopped while the permission was asked
    if (!m_source)
        m_source = QGeoPositionInfoSource::createDefaultSource(this);
    if (!m_source) {
        fail(tr("Aucune source de position sur cet appareil"));
        return;
    }
    if (!m_connected) {
        m_connected = true;
        m_source->setPreferredPositioningMethods(QGeoPositionInfoSource::AllPositioningMethods);
        m_source->setUpdateInterval(1000);
        connect(m_source, &QGeoPositionInfoSource::positionUpdated, this,
                [this](const QGeoPositionInfo &info) { take(info, false); });
        connect(m_source, &QGeoPositionInfoSource::errorOccurred, this, [this](QGeoPositionInfoSource::Error error) {
            switch (error) {
            case QGeoPositionInfoSource::NoError:
                return;
            case QGeoPositionInfoSource::AccessError:
                fail(tr("Accès à la position refusé : autorisez-le dans les réglages de l'appareil"));
                return;
            case QGeoPositionInfoSource::ClosedError:
                fail(tr("La localisation est coupée : activez-la dans les réglages de l'appareil"));
                return;
            case QGeoPositionInfoSource::UpdateTimeoutError:
                return;                              // the two-minute limit decides
            default:
                fail(tr("Position indisponible"));
                return;
            }
        });
    }
    m_found = false;
    m_best = 0;
    setStatus(tr("Recherche… À découvert, la première position des satellites peut prendre une à deux minutes."));
    m_limit.start();
    // What the device already knows, if recent: at once, better ones will follow.
    take(m_source->lastKnownPosition(false), true);
    if (m_busy)
        m_source->startUpdates();
#endif
}

void Gps::take(const QGeoPositionInfo &info, bool last)
{
#ifdef HAMMEMO_POSITIONING
    if (!m_busy || !info.isValid() || !info.coordinate().isValid())
        return;
    const double accuracy = info.hasAttribute(QGeoPositionInfo::HorizontalAccuracy)
        ? info.attribute(QGeoPositionInfo::HorizontalAccuracy) : qQNaN();
    const qint64 age = info.timestamp().isValid() ? qMax<qint64>(0, info.timestamp().secsTo(QDateTime::currentDateTimeUtc())) : 0;
    if (last && (!info.timestamp().isValid() || age > kOldest))
        return;
    // A position without its accuracy counts as a poor one; a last known one gives way to any new
    // fix, as the device may have moved since.
    const double rank = std::isnan(accuracy) ? 1e9 : accuracy;
    if (m_found && rank > m_best)
        return;
    m_found = true;
    m_best = last ? std::numeric_limits<double>::infinity() : rank;
    emit located(info.coordinate().latitude(), info.coordinate().longitude(), accuracy, last ? double(age) : 0.0);
    if (!last && rank <= kGoodEnough)
        finish();
    else
        setStatus(tr("Recherche d'une position plus précise…"));
#else
    Q_UNUSED(info);
    Q_UNUSED(last);
#endif
}

void Gps::finish()
{
#ifdef HAMMEMO_POSITIONING
    if (m_source)
        m_source->stopUpdates();
#endif
    m_limit.stop();
    setStatus({});
    setBusy(false);
}

void Gps::fail(const QString &message)
{
    if (!m_busy)
        return;
    finish();
    emit failed(message);
}

void Gps::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void Gps::setStatus(const QString &status)
{
    if (m_status == status)
        return;
    m_status = status;
    emit statusChanged();
}
