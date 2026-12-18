// SPDX-License-Identifier: GPL-3.0-or-later
#include "Database.h"

#include "Format.h"
#include "RadioMath.h"

#include <QFile>
#include <QJsonDocument>

#include <algorithm>
#include <cmath>

using namespace Qt::StringLiterals;

static QJsonObject loadJson(const QString &name)
{
    QFile file(u":/data/"_s + name);
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning("Missing data file %s", qPrintable(name));
        return {};
    }
    QJsonParseError error;
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &error);
    if (error.error != QJsonParseError::NoError)
        qWarning("%s: %s", qPrintable(name), qPrintable(error.errorString()));
    return doc.object();
}

Database::Database(QObject *parent)
    : QObject(parent)
    , m_bands(loadJson(u"bands.json"_s))
    , m_plans(loadJson(u"bandplans.json"_s))
    , m_spots(loadJson(u"spots.json"_s))
    , m_sheets(loadJson(u"sheets.json"_s))
    , m_cables(loadJson(u"cables.json"_s))
    , m_pages(loadJson(u"pages.json"_s).value(u"pages"_s).toArray().toVariantList())
    , m_toroids(loadJson(u"toroids.json"_s).value(u"toroids"_s).toArray().toVariantList())
    , m_tones(loadJson(u"tones.json"_s).toVariantMap())
{
    if (!m_calls.load(u":/data/cty.csv"_s, u":/data/dxcc_fr.json"_s))
        qWarning("Missing country file");
}

QStringList Database::sources() const
{
    QStringList list;
    const QJsonArray all = m_bands.value(u"sources"_s).toArray();
    for (const QJsonValue &v : all)
        list << v.toString();
    return list;
}

// --- Bands ---------------------------------------------------------------------------------------
static QJsonObject findById(const QJsonArray &list, const QString &id)
{
    for (const QJsonValue &v : list) {
        if (v[u"id"].toString() == id)
            return v.toObject();
    }
    return {};
}

static QJsonObject zoneObject(const QJsonObject &bands, const QString &id)
{
    const QJsonArray zones = bands.value(u"zones"_s).toArray();
    const QJsonObject z = findById(zones, id);
    return z.isEmpty() ? zones.first().toObject() : z;
}

QVariantMap Database::zone(const QString &id) const { return zoneObject(m_bands, id).toVariantMap(); }

QVariantMap Database::powerLimit(double hz, const QString &zoneId) const
{
    const QJsonObject z = zoneObject(m_bands, zoneId);
    const QString table = z.value(u"table"_s).toString();
    const QJsonArray bands = m_bands.value(u"bands"_s).toArray();
    for (const QJsonValue &b : bands) {
        if (!b[u"eirpMax"].isDouble())
            continue;
        const QJsonArray segs = b[u"alloc"][table].toArray();
        for (const QJsonValue &s : segs) {
            if (hz >= s[0].toDouble() && hz <= s[1].toDouble())
                return {{u"eirp"_s, b[u"eirpMax"].toDouble()}};
        }
    }
    if (!z.value(u"france"_s).toBool())
        return {};
    const QJsonArray rules = m_bands.value(u"power"_s)[u"france"].toArray();
    for (const QJsonValue &r : rules) {
        if (hz < r[u"below"].toDouble())
            return {{u"watts"_s, r[u"watts"].toDouble()}};
    }
    return {};
}

QVariantMap Database::bandInfo(const QJsonObject &b, const QJsonObject &z) const
{
    const QString table = z.value(u"table"_s).toString();
    const QJsonArray segs = b.value(u"alloc"_s)[table].toArray();
    if (segs.isEmpty())
        return {};
    const QJsonObject statuses = m_bands.value(u"status"_s).toObject();
    QVariantList list;
    for (const QJsonValue &s : segs) {
        const QJsonValue st = statuses.value(s[2].toString());
        list << QVariantMap{{u"a"_s, s[0].toDouble()}, {u"b"_s, s[1].toDouble()}, {u"status"_s, s[2].toString()},
                            {u"statusName"_s, st[u"name"].toString()}, {u"statusText"_s, st[u"text"].toString()},
                            {u"range"_s, format::range(s[0].toDouble(), s[1].toDouble())}};
    }
    const double a = segs.first()[0].toDouble();
    const double end = segs.last()[1].toDouble();

    QVariantList sat;
    const QJsonArray sats = b.value(u"sat"_s)[table].toArray();
    for (const QJsonValue &s : sats) {
        const QString way = s[3].toString();
        sat << QVariantMap{{u"range"_s, format::range(s[0].toDouble(), s[1].toDouble())},
                           {u"status"_s, s[2].toString()},
                           {u"statusName"_s, statuses.value(s[2].toString())[u"name"].toString()},
                           {u"way"_s, way == u"up"_s ? tr("montée uniquement") : way == u"down"_s ? tr("descente uniquement") : QString()}};
    }
    QStringList notes;
    const QJsonArray allNotes = b.value(u"notes"_s).toArray();
    for (const QJsonValue &n : allNotes) {
        const QJsonArray only = n[u"tables"].toArray();
        if (only.isEmpty() || only.contains(table))
            notes << n[u"text"].toString();
    }
    const double middle = (a + end) / 2;
    const QVariantMap limit = powerLimit(middle, z.value(u"id"_s).toString());
    QString power, powerShort;
    if (limit.contains(u"eirp"_s)) {
        powerShort = tr("%1 W PIRE").arg(format::number(limit[u"eirp"_s].toDouble()));
        power = powerShort;
    } else if (limit.contains(u"watts"_s)) {
        powerShort = tr("%1 W").arg(format::number(limit[u"watts"_s].toDouble()));
        power = tr("%1 crête à la sortie de l'émetteur").arg(powerShort);
    } else {
        power = tr("Fixée par chaque administration nationale");
    }
    QString bandwidth;
    if (z.value(u"france"_s).toBool()) {
        bandwidth = tr("Pas de limite chiffrée");
        const QJsonArray rules = m_bands.value(u"power"_s)[u"bandwidth"].toArray();
        for (const QJsonValue &r : rules) {
            if (middle < r[u"below"].toDouble()) {
                bandwidth = tr("%1 occupés au maximum").arg(format::si(r[u"hz"].toDouble(), u"Hz"_s));
                break;
            }
        }
    }
    return {{u"id"_s, b.value(u"id"_s).toString()}, {u"name"_s, b.value(u"name"_s).toString()},
            {u"range"_s, b.value(u"range"_s).toString()}, {u"a"_s, a}, {u"b"_s, end},
            {u"limits"_s, format::range(a, end)}, {u"width"_s, format::si(end - a, u"Hz"_s)},
            {u"segments"_s, list}, {u"sat"_s, sat}, {u"notes"_s, notes},
            {u"power"_s, power}, {u"powerShort"_s, powerShort}, {u"bandwidth"_s, bandwidth}};
}

QVariantList Database::bands(const QString &zoneId) const
{
    const QJsonObject z = zoneObject(m_bands, zoneId);
    QVariantList list;
    const QJsonArray bands = m_bands.value(u"bands"_s).toArray();
    for (const QJsonValue &b : bands) {
        const QVariantMap info = bandInfo(b.toObject(), z);
        if (!info.isEmpty())
            list << info;
    }
    return list;
}

QVariantMap Database::band(const QString &bandId, const QString &zoneId) const
{
    const QJsonObject b = findById(m_bands.value(u"bands"_s).toArray(), bandId);
    QVariantMap info = bandInfo(b, zoneObject(m_bands, zoneId));
    if (info.isEmpty() && !b.isEmpty())
        info = {{u"id"_s, bandId}, {u"name"_s, b.value(u"name"_s).toString()}, {u"closed"_s, true}};
    return info;
}

QStringList Database::zonesWithBand(const QString &bandId) const
{
    const QJsonObject alloc = findById(m_bands.value(u"bands"_s).toArray(), bandId).value(u"alloc"_s).toObject();
    QStringList names;
    const QJsonArray zones = m_bands.value(u"zones"_s).toArray();
    for (const QJsonValue &z : zones) {
        if (!alloc.value(z[u"table"].toString()).toArray().isEmpty())
            names << z[u"short"].toString();
    }
    return names;
}

QVariantList Database::plan(const QString &bandId, const QString &zoneId) const
{
    const QJsonObject z = zoneObject(m_bands, zoneId);
    const QString region = QString::number(z.value(u"region"_s).toInt());
    const QJsonArray segs = m_plans.value(u"plans"_s)[region][bandId].toArray();
    const QVariantMap info = band(bandId, zoneId);
    const double low = info.value(u"a"_s).toDouble(), high = info.value(u"b"_s).toDouble();
    const QJsonObject categories = m_plans.value(u"categories"_s).toObject();
    QVariantList list;
    for (const QJsonValue &s : segs) {
        const double a = s[u"a"].toDouble(), b = s[u"b"].toDouble(), bw = s[u"bw"].toDouble();
        QVariantList centres;
        const QJsonArray all = s[u"c"].toArray();
        for (const QJsonValue &c : all) {
            centres << QVariantMap{{u"hz"_s, c[0].toDouble()}, {u"text"_s, c[1].toString()},
                                   {u"label"_s, format::frequency(c[0].toDouble())}};
        }
        const QString cat = s[u"cat"].toString();
        list << QVariantMap{{u"a"_s, a}, {u"b"_s, b}, {u"range"_s, format::range(a, b)}, {u"cat"_s, cat},
                            {u"catName"_s, categories.value(cat).toString()},
                            {u"use"_s, s[u"use"].toString()}, {u"bw"_s, bw > 0 ? format::si(bw, u"Hz"_s) : QString()},
                            {u"centres"_s, centres}, {u"outside"_s, b <= low || a >= high}};
    }
    return list;
}

QString Database::planSource(const QString &zoneId) const
{
    const QString region = QString::number(zoneObject(m_bands, zoneId).value(u"region"_s).toInt());
    return m_plans.value(u"sources"_s)[region].toString();
}

QVariantMap Database::describe(double hz, const QString &zoneId) const
{
    QVariantMap r{{u"hz"_s, hz}, {u"label"_s, format::frequency(hz)}, {u"allowed"_s, false}};
    const QVariantMap z = zone(zoneId);
    const QString place = z.value(u"short"_s).toString();
    const QVariantList open = bands(zoneId);
    for (const QVariant &v : open) {
        const QVariantMap b = v.toMap();
        const QVariantList segs = b[u"segments"_s].toList();
        for (const QVariant &sv : segs) {
            const QVariantMap s = sv.toMap();
            if (hz < s[u"a"_s].toDouble() || hz > s[u"b"_s].toDouble())
                continue;
            r[u"allowed"_s] = true;
            r[u"band"_s] = b[u"id"_s];
            r[u"bandName"_s] = b[u"name"_s];
            r[u"status"_s] = s[u"status"_s];
            r[u"statusName"_s] = s[u"statusName"_s];
            r[u"power"_s] = b[u"powerShort"_s];
            const QVariantList segments = plan(b[u"id"_s].toString(), zoneId);
            for (const QVariant &pv : segments) {
                const QVariantMap p = pv.toMap();
                if (hz >= p[u"a"_s].toDouble() && hz < p[u"b"_s].toDouble()) {
                    r[u"usage"_s] = p[u"use"_s];
                    r[u"cat"_s] = p[u"cat"_s];
                    r[u"bw"_s] = p[u"bw"_s];
                }
            }
            r[u"text"_s] = tr("Bande %1, statut %2").arg(b[u"name"_s].toString(), s[u"statusName"_s].toString().toLower());
            return r;
        }
    }
    r[u"text"_s] = tr("Hors des bandes amateurs (%1)").arg(place);
    return r;
}

// --- Spots ---------------------------------------------------------------------------------------
static bool inRegion(const QJsonValue &spot, int region)
{
    const QString r = spot[u"reg"].toString();
    return region <= 0 || r.isEmpty() || r.toInt() == region;
}

static QVariantMap spotMap(const QJsonValue &s)
{
    return {{u"hz"_s, s[u"hz"].toDouble()}, {u"label"_s, format::frequency(s[u"hz"].toDouble())},
            {u"name"_s, s[u"name"].toString()}, {u"cat"_s, s[u"cat"].toString()}, {u"note"_s, s[u"note"].toString()}};
}

QVariantList Database::spots(const QStringList &categories, int region) const
{
    QVariantList list;
    const QJsonArray all = m_spots.value(u"spots"_s).toArray();
    for (const QJsonValue &s : all) {
        if (categories.contains(s[u"cat"].toString()) && inRegion(s, region))
            list << spotMap(s);
    }
    return list;
}

QVariantList Database::spotsBetween(double a, double b, int region) const
{
    QVariantList list;
    const QJsonArray all = m_spots.value(u"spots"_s).toArray();
    for (const QJsonValue &s : all) {
        const double f = s[u"hz"].toDouble();
        if (f >= a && f <= b && s[u"cat"].toString() != u"eta"_s && inRegion(s, region))
            list << spotMap(s);
    }
    return list;
}

QString Database::spotSource() const
{
    QStringList list;
    const QJsonArray all = m_spots.value(u"sources"_s).toArray();
    for (const QJsonValue &v : all)
        list << v.toString();
    return list.join(u" ; "_s);
}

// --- Sheets and pages ----------------------------------------------------------------------------
QVariantMap Database::sheet(const QString &id) const { return m_sheets.value(id).toObject().toVariantMap(); }

QVariantMap Database::page(const QString &id) const
{
    for (const QVariant &p : m_pages) {
        if (p.toMap().value(u"id"_s) == id)
            return p.toMap();
    }
    return {};
}

QVariantList Database::pagesIn(const QString &section) const
{
    QVariantList groups;
    QStringList order;
    QHash<QString, QVariantList> byGroup;
    for (const QVariant &p : m_pages) {
        const QVariantMap m = p.toMap();
        if (m[u"section"_s] != section)
            continue;
        const QString g = m[u"group"_s].toString();
        if (!order.contains(g))
            order << g;
        byGroup[g] << m;
    }
    for (const QString &g : std::as_const(order))
        groups << QVariantMap{{u"group"_s, g}, {u"pages"_s, byGroup[g]}};
    return groups;
}

// --- Cables --------------------------------------------------------------------------------------
QVariantMap Database::cable(const QString &name) const
{
    const QJsonArray all = m_cables.value(u"cables"_s).toArray();
    for (const QJsonValue &c : all) {
        if (c[u"name"].toString() == name)
            return c.toObject().toVariantMap();
    }
    return {};
}

double Database::cableLoss(const QString &name, double hz) const
{
    const QVariantList pts = cable(name).value(u"pts"_s).toList();
    std::vector<radio::LossPoint> points;
    for (const QVariant &p : pts)
        points.emplace_back(p.toList().at(0).toDouble(), p.toList().at(1).toDouble());
    return radio::lossPer100m(points, hz / 1e6);
}

// --- Call signs ----------------------------------------------------------------------------------
QVariantMap Database::entityMap(const Entity &e) const
{
    static const QHash<QString, QString> continents = {
        {u"EU"_s, tr("Europe")}, {u"AF"_s, tr("Afrique")}, {u"AS"_s, tr("Asie")}, {u"OC"_s, tr("Océanie")},
        {u"NA"_s, tr("Amérique du Nord")}, {u"SA"_s, tr("Amérique du Sud")}, {u"AN"_s, tr("Antarctique")}};
    return {{u"prefix"_s, e.prefix}, {u"name"_s, e.name}, {u"english"_s, e.english},
            {u"continent"_s, continents.value(e.continent, e.continent)}, {u"cq"_s, e.cq}, {u"itu"_s, e.itu},
            {u"lat"_s, e.lat}, {u"lon"_s, e.lon}, {u"utc"_s, e.utcOffset}, {u"wae"_s, e.waeOnly},
            {u"prefixes"_s, e.aliases.join(u" "_s)}};
}

QVariantMap Database::callsign(const QString &call) const
{
    const CallInfo info = m_calls.find(call);
    if (info.entity < 0)
        return {};
    QVariantMap m = entityMap(m_calls.entities().at(info.entity));
    m[u"cq"_s] = info.cq;
    m[u"itu"_s] = info.itu;
    m[u"matched"_s] = info.matched;
    return m;
}

QVariantList Database::countries(const QString &filter) const
{
    const QString f = format::fold(filter.trimmed());
    const QString up = filter.trimmed().toUpper();
    QVector<const Entity *> found;
    for (const Entity &e : m_calls.entities()) {
        if (f.isEmpty() || format::fold(e.name).contains(f) || format::fold(e.english).contains(f)
            || e.prefix == up || (up.size() >= 2 && e.aliases.contains(up)))
            found << &e;
    }
    std::sort(found.begin(), found.end(), [](const Entity *a, const Entity *b) {
        return format::fold(a->name) < format::fold(b->name);
    });
    QVariantList list;
    for (const Entity *e : std::as_const(found))
        list << entityMap(*e);
    return list;
}
