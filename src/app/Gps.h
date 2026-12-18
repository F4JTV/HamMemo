// SPDX-License-Identifier: GPL-3.0-or-later
// The position of the device, when Qt Positioning was there at build time and the device has a source.
//
// A search gives the first position it can, then better ones as they come: a recent last known
// position at once, the network in a few seconds, satellites once they are received. It stops at
// 20 m, after two minutes, or when asked.
#pragma once

#include <QObject>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class QGeoPositionInfo;
class QGeoPositionInfoSource;

class Gps : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool available READ available CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)

public:
    explicit Gps(QObject *parent = nullptr);
    bool available() const;
    bool busy() const { return m_busy; }
    QString status() const { return m_status; }
    // Asks for the permission first where the platform wants it.
    Q_INVOKABLE void locate();
    // Stops the search; the positions already given stay.
    Q_INVOKABLE void stop();
    // In place of the default source of the system, which is then not created (for tests).
    void useSource(QGeoPositionInfoSource *source);

signals:
    void busyChanged();
    void statusChanged();
    // Each better position: accuracy in metres (NaN when unknown), age in seconds (0 for a new fix).
    void located(double lat, double lon, double accuracy, double age);
    void failed(const QString &message);

private:
    void start();
    void take(const QGeoPositionInfo &info, bool last);
    void finish();
    void fail(const QString &message);
    void setBusy(bool busy);
    void setStatus(const QString &status);

    QGeoPositionInfoSource *m_source = nullptr;
    QTimer m_limit;
    bool m_connected = false;
    bool m_busy = false;
    bool m_found = false;
    double m_best = 0;               // accuracy of the best position given, metres
    QString m_status;
};
