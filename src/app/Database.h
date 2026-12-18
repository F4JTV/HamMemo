// SPDX-License-Identifier: GPL-3.0-or-later
// Read-only reference data: bands, band plans, frequencies, memo sheets, cables, call sign prefixes.
#pragma once

#include "CallsignLookup.h"

#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class Database : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QVariantList zones READ zones CONSTANT)
    Q_PROPERTY(QVariantList pages READ pages CONSTANT)
    Q_PROPERTY(QVariantList cables READ cables CONSTANT)
    Q_PROPERTY(QVariantList toroids READ toroids CONSTANT)
    Q_PROPERTY(QVariantMap tones READ tones CONSTANT)
    Q_PROPERTY(QVariantMap planCategories READ planCategories CONSTANT)
    Q_PROPERTY(QVariantMap statuses READ statuses CONSTANT)
    Q_PROPERTY(QStringList sources READ sources CONSTANT)
    Q_PROPERTY(QString checked READ checked CONSTANT)

public:
    explicit Database(QObject *parent = nullptr);

    QVariantList zones() const { return m_bands.value(QStringLiteral("zones")).toArray().toVariantList(); }
    QVariantList pages() const { return m_pages; }
    QVariantList cables() const { return m_cables.value(QStringLiteral("cables")).toArray().toVariantList(); }
    QVariantList toroids() const { return m_toroids; }
    QVariantMap tones() const { return m_tones; }
    QVariantMap planCategories() const { return m_plans.value(QStringLiteral("categories")).toObject().toVariantMap(); }
    QVariantMap statuses() const { return m_bands.value(QStringLiteral("status")).toObject().toVariantMap(); }
    QStringList sources() const;
    QString checked() const { return m_bands.value(QStringLiteral("checked")).toString(); }
    const CallsignLookup &calls() const { return m_calls; }

    Q_INVOKABLE QVariantMap zone(const QString &zoneId) const;
    // Bands open in a zone, with their limits, statuses and power rule.
    Q_INVOKABLE QVariantList bands(const QString &zoneId) const;
    Q_INVOKABLE QVariantMap band(const QString &bandId, const QString &zoneId) const;
    Q_INVOKABLE QVariantList plan(const QString &bandId, const QString &zoneId) const;
    Q_INVOKABLE QString planSource(const QString &zoneId) const;
    // Zones (by id) where a band is open, for the bands closed in the current one.
    Q_INVOKABLE QStringList zonesWithBand(const QString &bandId) const;
    // {band, bandName, allowed, status, statusName, segment, usage, limitWatts, limitEirp, text}
    Q_INVOKABLE QVariantMap describe(double hz, const QString &zoneId) const;
    // Maximum power: {watts} at the transmitter output or {eirp}; empty outside the French rules.
    Q_INVOKABLE QVariantMap powerLimit(double hz, const QString &zoneId) const;

    Q_INVOKABLE QVariantList spots(const QStringList &categories, int region) const;
    Q_INVOKABLE QVariantList spotsBetween(double a, double b, int region) const;
    Q_INVOKABLE QString spotSource() const;
    Q_INVOKABLE QVariantMap sheet(const QString &id) const;
    Q_INVOKABLE QVariantMap page(const QString &id) const;
    Q_INVOKABLE QVariantList pagesIn(const QString &section) const;   // [{group, pages}]

    Q_INVOKABLE double cableLoss(const QString &cable, double hz) const;   // dB per 100 m
    Q_INVOKABLE QVariantMap cable(const QString &name) const;
    Q_INVOKABLE QString cableSource() const { return m_cables.value(QStringLiteral("source")).toString(); }

    Q_INVOKABLE QVariantMap callsign(const QString &call) const;
    Q_INVOKABLE QVariantList countries(const QString &filter) const;

private:
    QVariantMap bandInfo(const QJsonObject &band, const QJsonObject &zone) const;
    QVariantMap entityMap(const Entity &e) const;

    QJsonObject m_bands, m_plans, m_spots, m_sheets, m_cables;
    QVariantList m_pages, m_toroids;
    QVariantMap m_tones;
    CallsignLookup m_calls;
};
