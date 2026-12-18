// SPDX-License-Identifier: GPL-3.0-or-later
#include "Calc.h"

#include "Coordinates.h"
#include "Format.h"
#include "RadioMath.h"

#include <QDateTime>
#include <QTimeZone>

#include <cmath>

using namespace Qt::StringLiterals;

static std::vector<double> toVector(const QVariantList &list)
{
    std::vector<double> v;
    for (const QVariant &x : list)
        v.push_back(x.toDouble());
    return v;
}

double Calc::dipoleGain() const { return radio::kDipoleGain; }

double Calc::parse(const QString &t) const { return format::parse(t); }
QString Calc::num(double v, int s) const { return format::number(v, s); }
QString Calc::fixed(double v, int d) const { return format::fixed(v, d); }
QString Calc::si(double v, const QString &u, int s) const { return format::si(v, u, s); }
QString Calc::freq(double hz) const { return format::frequency(hz); }
QString Calc::plain(double v, int s) const
{
    if (!std::isfinite(v))
        return {};
    QString t = QString::number(v, 'g', s);
    return t.contains(u'e') ? t : t.replace(u'.', u',');
}

double Calc::wToDbm(double w) const { return radio::wattsToDbm(w); }
double Calc::dbmToW(double d) const { return radio::dbmToWatts(d); }
double Calc::wToV(double w, double r) const { return radio::wattsToVolts(w, r); }
double Calc::vToW(double v, double r) const { return radio::voltsToWatts(v, r); }
double Calc::vToDbuv(double v) const { return radio::voltsToDbuv(v); }
double Calc::dbuvToV(double d) const { return radio::dbuvToVolts(d); }
double Calc::dbToPower(double d) const { return radio::dbToPowerRatio(d); }
double Calc::powerToDb(double r) const { return radio::powerRatioToDb(r); }
double Calc::dbToVoltage(double d) const { return radio::dbToVoltageRatio(d); }
double Calc::voltageToDb(double r) const { return radio::voltageRatioToDb(r); }
double Calc::sToDbm(double s, double o, bool vhf) const { return radio::sToDbm(s, o, vhf); }

QVariantMap Calc::dbmToS(double dbm, bool vhf) const
{
    if (!std::isfinite(dbm))
        return {{u"text"_s, u"—"_s}};
    const auto r = radio::dbmToS(dbm, vhf);
    const double s = std::round(r.s * 10) / 10;
    const QString text = r.over >= 0.5 ? tr("S9 + %1 dB").arg(format::number(std::round(r.over)))
                                       : u"S"_s + format::number(s, 2);
    return {{u"s"_s, r.s}, {u"over"_s, r.over}, {u"text"_s, text}};
}

QVariantMap Calc::radiated(double tx, double loss, double gain) const
{
    const auto r = radio::radiated(tx, loss, gain);
    return {{u"antenna"_s, r.antennaWatts}, {u"erp"_s, r.erpWatts}, {u"eirp"_s, r.eirpWatts}, {u"net"_s, r.netDb}};
}

double Calc::wavelength(double hz) const { return radio::wavelength(hz); }

QVariantMap Calc::ohm(double u, double i, double r, double p) const
{
    const auto o = radio::ohm(u, i, r, p);
    return {{u"u"_s, o.u}, {u"i"_s, o.i}, {u"r"_s, o.r}, {u"p"_s, o.p}};
}

double Calc::series(const QVariantList &v) const { return radio::seriesSum(toVector(v)); }
double Calc::parallel(const QVariantList &v) const { return radio::parallelSum(toVector(v)); }
double Calc::xl(double f, double l) const { return radio::inductorReactance(f, l); }
double Calc::xc(double f, double c) const { return radio::capacitorReactance(f, c); }
double Calc::resonanceF(double l, double c) const { return radio::resonantFrequency(l, c); }
double Calc::resonanceL(double f, double c) const { return radio::resonantInductance(f, c); }
double Calc::resonanceC(double f, double l) const { return radio::resonantCapacitance(f, l); }

QVariantMap Calc::tuned(double l, double c, double r) const
{
    const auto t = radio::tunedCircuit(l, c, r);
    return {{u"f"_s, t.f}, {u"q"_s, t.q}, {u"bandwidth"_s, t.bandwidth}, {u"z"_s, t.parallelZ}};
}

QVariantMap Calc::rlc(double f, double r, double l, double c) const
{
    const auto z = radio::rlcSeries(f, r, l, c);
    return {{u"xl"_s, z.xl}, {u"xc"_s, z.xc}, {u"x"_s, z.x}, {u"z"_s, z.z}, {u"phase"_s, z.phaseDeg}};
}

double Calc::rc(double r, double c) const { return radio::rcCutoff(r, c); }
double Calc::rl(double r, double l) const { return radio::rlCutoff(r, l); }

QVariantMap Calc::pad(double db, double z, bool pi) const
{
    const auto p = pi ? radio::piPad(db, z) : radio::tPad(db, z);
    return {{u"side"_s, p.side}, {u"middle"_s, p.middle}};
}

QVariantMap Calc::wire(double m, double d, double rho, double hz, double mur) const
{
    const auto w = radio::wireResistance(m, d, rho, hz, mur);
    return {{u"dc"_s, w.dc}, {u"ac"_s, w.ac}, {u"depth"_s, w.depth}};
}

double Calc::coilL(double n, double r, double l) const { return radio::airCoilInductance(n, r, l); }
double Calc::coilN(double h, double r, double l) const { return radio::airCoilTurns(h, r, l); }
double Calc::toroidL(double n, double al) const { return radio::toroidInductance(n, al); }
double Calc::toroidN(double h, double al) const { return radio::toroidTurns(h, al); }

QVariantMap Calc::swr(const QString &kind, double v) const
{
    double rho = radio::nan();
    if (kind == u"swr"_s) rho = radio::swrToRho(v);
    else if (kind == u"rho"_s) rho = v >= 0 && v < 1 ? v : radio::nan();
    else if (kind == u"rl"_s) rho = radio::returnLossToRho(v);
    else if (kind == u"reflected"_s) rho = v >= 0 && v < 100 ? std::sqrt(v / 100) : radio::nan();
    return {{u"swr"_s, radio::rhoToSwr(rho)}, {u"rho"_s, rho}, {u"rl"_s, radio::rhoToReturnLoss(rho)},
            {u"reflected"_s, rho * rho * 100}, {u"mismatch"_s, radio::mismatchLoss(rho)}};
}

double Calc::lineLoss(double a, double s) const { return radio::lineLossWithSwr(a, s); }
double Calc::quarterWaveZ(double a, double b) const { return radio::quarterWaveZ(a, b); }

QVariantList Calc::yagis(double hz) const
{
    const double w = radio::wavelength(hz);
    QVariantList out;
    for (const radio::Yagi &y : radio::yagiDesigns()) {
        QVariantList parts;
        double position = 0;
        parts << QVariantMap{{u"name"_s, tr("Réflecteur")}, {u"length"_s, y.reflector * w}, {u"position"_s, 0.0}};
        position += y.reflectorSpacing;
        // TN 688 tunes the driven element (folded dipole) for resonance; 0.47 wavelength is the start point.
        parts << QVariantMap{{u"name"_s, tr("Dipôle")}, {u"length"_s, 0.47 * w}, {u"position"_s, position * w}};
        int n = 1;
        for (double d : y.directors) {
            position += y.directorSpacing;
            parts << QVariantMap{{u"name"_s, tr("Directeur %1").arg(n++)}, {u"length"_s, d * w}, {u"position"_s, position * w}};
        }
        out << QVariantMap{{u"elements"_s, y.elements}, {u"gain"_s, y.gainDbd}, {u"boom"_s, position * w},
                           {u"diameter"_s, 0.0085 * w}, {u"parts"_s, parts}};
    }
    return out;
}

QString Calc::locator(double lat, double lon, int pairs) const { return QString::fromStdString(radio::toLocator(lat, lon, pairs)); }

QVariantMap Calc::position(const QString &loc) const
{
    const auto p = radio::fromLocator(loc.trimmed().toStdString());
    return {{u"ok"_s, p.ok}, {u"lat"_s, p.lat}, {u"lon"_s, p.lon}};
}

QVariantMap Calc::path(double la1, double lo1, double la2, double lo2) const
{
    return {{u"km"_s, radio::distanceKm(la1, lo1, la2, lo2)}, {u"bearing"_s, radio::bearing(la1, lo1, la2, lo2)},
            {u"back"_s, radio::bearing(la2, lo2, la1, lo1)}};
}

QString Calc::compass(double d) const
{
    if (!std::isfinite(d))
        return {};
    static const char *names[] = {"N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSO", "SO", "OSO", "O", "ONO", "NO", "NNO"};
    return QString::fromLatin1(names[int(std::floor(std::fmod(d + 360, 360) / 22.5 + 0.5)) % 16]);
}

QString Calc::dms(double v, bool latitude) const
{
    if (!std::isfinite(v))
        return u"—"_s;
    long total = std::lround(std::fabs(v) * 3600);
    const QString side = latitude ? (v < 0 ? u"S"_s : u"N"_s) : (v < 0 ? u"O"_s : u"E"_s);
    return u"%1° %2′ %3″ %4"_s.arg(total / 3600).arg(total / 60 % 60, 2, 10, QLatin1Char('0')).arg(total % 60, 2, 10, QLatin1Char('0')).arg(side);
}

QVariantMap Calc::readPosition(const QString &kind, const QString &text) const
{
    const std::string s = text.trimmed().toStdString();
    geo::Position p{qQNaN(), qQNaN(), false};
    if (kind == u"deg"_s) {
        p = geo::parseDegrees(s);
    } else if (kind == u"utm"_s) {
        p = geo::parseUtm(s);
    } else if (kind == u"mgrs"_s) {
        p = geo::parseMgrs(s);
    } else if (kind == u"l93"_s || kind == u"l2e"_s) {
        const geo::Plane q = geo::parsePlane(s);
        if (q.ok)
            p = kind == u"l93"_s ? geo::fromLambert93(q.x, q.y) : geo::fromLambert2e(q.x, q.y);
    } else if (kind == u"dfci"_s) {
        p = geo::parseDfci(s);
    } else if (kind == u"loc"_s) {
        const radio::LatLon l = radio::fromLocator(s);
        if (l.ok) {
            // Height of the square from north to south: 10°, 1°, 2.5′, 15″, 0.625″.
            static const double steps[] = {10, 1, 1.0 / 24, 1.0 / 240, 1.0 / 5760};
            p = {l.lat, l.lon, true, steps[s.size() / 2 - 1] / 2 * 111320};
        }
    } else if (kind == u"gars"_s) {
        p = geo::parseGars(s);
    }
    return {{u"ok"_s, p.ok}, {u"lat"_s, p.lat}, {u"lon"_s, p.lon}, {u"cell"_s, p.ok ? p.cell : 0.0}};
}

// Spaces become no-break spaces, and \x01 the one ordinary space.
static void replaceSpaces(std::string &s)
{
    std::string out;
    for (char c : s)
        out += c == ' ' ? std::string("\xC2\xA0") : c == '\x01' ? std::string(" ") : std::string(1, c);
    s = out;
}

QVariantList Calc::positionFormats(double lat, double lon) const
{
    QVariantList rows;
    if (!(std::fabs(lat) <= 90 && std::isfinite(lon)))
        return rows;
    auto row = [&rows](const QString &id, const QString &label, const std::string &value, const QString &detail) {
        rows << QVariantMap{{u"id"_s, id}, {u"label"_s, label}, {u"detail"_s, detail},
                            {u"value"_s, value.empty() ? u"—"_s : QString::fromStdString(value)}};
    };
    // Each angle in one piece: a line break may only come between the latitude and the longitude.
    auto angles = [lat, lon](bool seconds) {
        std::string a = geo::formatAngle(lat, true, seconds) + "\x01" + geo::formatAngle(lon, false, seconds);
        replaceSpaces(a);
        return a;
    };
    row(u"dd"_s, tr("Degrés décimaux (DD)"), geo::formatDecimal(lat, lon), tr("Nord et est positifs"));
    row(u"dm"_s, tr("Degrés et minutes (DM)"), angles(false), {});
    row(u"dms"_s, tr("Degrés, minutes, secondes (DMS)"), angles(true), {});
    const geo::Utm u = geo::toUtm(lat, lon);
    if (u.zone > 0)
        row(u"utm"_s, tr("UTM"), geo::formatUtm(u), tr("Zone %1, bande %2, est puis nord en mètres").arg(u.zone).arg(QChar::fromLatin1(u.band)));
    else
        row(u"utm"_s, tr("UPS"), geo::formatUtm(u), u.north ? tr("Stéréographique polaire, pôle Nord") : tr("Stéréographique polaire, pôle Sud"));
    row(u"mgrs"_s, tr("MGRS"), geo::toMgrs(lat, lon), tr("Carré de 1 m"));
    const geo::Plane l93 = geo::toLambert93(lat, lon);
    auto plane = [](const geo::Plane &q) {
        std::string s = geo::formatPlane(q);
        const std::size_t gap = s.find("  ");
        if (gap != std::string::npos)
            s.replace(gap, 2, "\x01");
        replaceSpaces(s);
        return s;
    };
    row(u"l93"_s, tr("Lambert 93"), plane(l93), l93.ok ? tr("RGF93, en mètres") : tr("France métropolitaine seulement"));
    const geo::Plane l2e = geo::toLambert2e(lat, lon);
    row(u"l2e"_s, tr("Lambert II étendu"), plane(l2e), l2e.ok ? tr("NTF, en mètres") : tr("France métropolitaine seulement"));
    const std::string dfci = geo::toDfci(lat, lon);
    static const char *zones[] = {QT_TR_NOOP("quart nord-ouest"), QT_TR_NOOP("quart nord-est"), QT_TR_NOOP("quart sud-est"),
                                  QT_TR_NOOP("quart sud-ouest"), QT_TR_NOOP("kilomètre central")};
    row(u"dfci"_s, tr("Carroyage DFCI"), dfci,
        dfci.empty() ? tr("France métropolitaine seulement") : tr("Carreau de 2 km %1, %2").arg(QString::fromStdString(dfci.substr(0, 6)), tr(zones[dfci.back() - '1'])));
    const QString loc = QString::fromStdString(radio::toLocator(lat, lon, 5)).toUpper();
    row(u"loc"_s, tr("Locator"), loc.toStdString(), tr("%1 · %2 · %3").arg(loc.left(4), loc.left(6), loc.left(8)));
    row(u"gars"_s, tr("GARS"), geo::toGars(lat, lon), tr("Case de 5′ de côté"));
    return rows;
}

double Calc::freeSpaceLoss(double km, double hz) const { return radio::freeSpaceLoss(km, hz); }
double Calc::fresnel(double hz, double a, double b) const { return radio::fresnelRadius(hz, a, b); }
double Calc::horizon(double a, double b) const { return radio::radioHorizonKm(a, b); }
double Calc::bulge(double a, double b) const { return radio::earthBulge(a, b); }
double Calc::nfToKelvin(double nf) const { return radio::noiseFigureToKelvin(nf); }
double Calc::noiseFloor(double nf, double hz) const { return radio::noiseFloorDbm(nf, hz); }
double Calc::fieldLimit(double hz) const { return radio::fieldLimit(hz); }
double Calc::field(double e, double m, double g) const { return radio::fieldStrength(e, m, g); }
double Calc::safeDistance(double e, double hz, double g) const { return radio::safeDistance(e, hz, g); }
double Calc::decodeR(const QString &m) const { return radio::decodeResistor(m.toStdString()); }
double Calc::decodeC(const QString &m) const { return radio::decodeCapacitor(m.toStdString()); }

static QVariantMap beaconMap(int index)
{
    const radio::Beacon &b = radio::beacons()[std::size_t(index)];
    return {{u"call"_s, QString::fromUtf8(b.call)}, {u"place"_s, QString::fromUtf8(b.place)}, {u"lat"_s, b.lat}, {u"lon"_s, b.lon}};
}

QVariantList Calc::beaconsOnAir(double ms) const
{
    static const double bands[5] = {14.100e6, 18.110e6, 21.150e6, 24.930e6, 28.200e6};
    QVariantList list;
    for (int b = 0; b < 5; ++b) {
        QVariantMap m = beaconMap(radio::beaconOnAir(b, qint64(ms / 1000)));
        m[u"hz"_s] = bands[b];
        list << m;
    }
    return list;
}

QVariantList Calc::beaconList() const
{
    QVariantList list;
    for (int i = 0; i < 18; ++i) {
        QVariantMap m = beaconMap(i);
        m[u"offset"_s] = u"%1:%2"_s.arg(i * 10 / 60).arg(i * 10 % 60, 2, 10, QLatin1Char('0'));
        list << m;
    }
    return list;
}

QString Calc::utcTime(double ms, bool seconds) const
{
    return QDateTime::fromMSecsSinceEpoch(qint64(ms), QTimeZone::utc()).toString(seconds ? u"HH:mm:ss"_s : u"HH:mm"_s);
}
