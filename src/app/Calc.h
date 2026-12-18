// SPDX-License-Identifier: GPL-3.0-or-later
// QML face of RadioMath and Format. SI units; NaN in, NaN (shown as a dash) out.
#pragma once

#include <QObject>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class Calc : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(double dipoleGain READ dipoleGain CONSTANT)

public:
    explicit Calc(QObject *parent = nullptr) : QObject(parent) {}
    double dipoleGain() const;

    // Text
    Q_INVOKABLE double parse(const QString &text) const;
    Q_INVOKABLE QString num(double v, int significant = 4) const;
    Q_INVOKABLE QString fixed(double v, int decimals) const;
    Q_INVOKABLE QString si(double v, const QString &unit, int significant = 4) const;
    Q_INVOKABLE QString freq(double hz) const;
    Q_INVOKABLE QString plain(double v, int significant = 6) const;      // for an input field: no spaces

    // Levels
    Q_INVOKABLE double wToDbm(double w) const;
    Q_INVOKABLE double dbmToW(double dbm) const;
    Q_INVOKABLE double wToV(double w, double ohms) const;
    Q_INVOKABLE double vToW(double v, double ohms) const;
    Q_INVOKABLE double vToDbuv(double v) const;
    Q_INVOKABLE double dbuvToV(double d) const;
    Q_INVOKABLE double dbToPower(double db) const;
    Q_INVOKABLE double powerToDb(double r) const;
    Q_INVOKABLE double dbToVoltage(double db) const;
    Q_INVOKABLE double voltageToDb(double r) const;
    Q_INVOKABLE double sToDbm(double s, double over, bool vhf) const;
    Q_INVOKABLE QVariantMap dbmToS(double dbm, bool vhf) const;          // {s, over, text}
    Q_INVOKABLE QVariantMap radiated(double txW, double lossDb, double gainDbi) const; // {antenna, erp, eirp, net}

    // Electricity
    Q_INVOKABLE double wavelength(double hz) const;
    Q_INVOKABLE QVariantMap ohm(double u, double i, double r, double p) const;
    Q_INVOKABLE double series(const QVariantList &values) const;
    Q_INVOKABLE double parallel(const QVariantList &values) const;
    Q_INVOKABLE double xl(double hz, double h) const;
    Q_INVOKABLE double xc(double hz, double f) const;
    Q_INVOKABLE double resonanceF(double h, double f) const;
    Q_INVOKABLE double resonanceL(double hz, double f) const;
    Q_INVOKABLE double resonanceC(double hz, double h) const;
    Q_INVOKABLE QVariantMap tuned(double h, double f, double ohms) const;             // {f, q, bandwidth, z}
    Q_INVOKABLE QVariantMap rlc(double hz, double ohms, double h, double f) const;    // {xl, xc, x, z, phase}
    Q_INVOKABLE double rc(double ohms, double f) const;
    Q_INVOKABLE double rl(double ohms, double h) const;
    Q_INVOKABLE QVariantMap pad(double db, double z0, bool pi) const;                 // {side, middle}
    Q_INVOKABLE QVariantMap wire(double m, double diameterM, double rho, double hz, double mur) const; // {dc, ac, depth}

    // Coils and lines
    Q_INVOKABLE double coilL(double n, double radiusCm, double lengthCm) const;
    Q_INVOKABLE double coilN(double h, double radiusCm, double lengthCm) const;
    Q_INVOKABLE double toroidL(double n, double al) const;
    Q_INVOKABLE double toroidN(double h, double al) const;
    Q_INVOKABLE QVariantMap swr(const QString &kind, double value) const; // kind: swr, rho, rl, reflected (%)
    Q_INVOKABLE double lineLoss(double matchedDb, double swrAtLoad) const;
    Q_INVOKABLE double quarterWaveZ(double a, double b) const;
    Q_INVOKABLE QVariantList yagis(double hz) const;

    // Paths
    Q_INVOKABLE QString locator(double lat, double lon, int pairs = 3) const;
    Q_INVOKABLE QVariantMap position(const QString &locator) const;       // {ok, lat, lon}
    Q_INVOKABLE QVariantMap path(double lat1, double lon1, double lat2, double lon2) const; // {km, bearing, back}
    Q_INVOKABLE QString compass(double degrees) const;
    Q_INVOKABLE QString dms(double degrees, bool latitude) const;
    // Coordinates. kind: deg, utm, mgrs, l93, l2e, dfci, loc or gars. cell: half the size of the
    // square the text names, metres (0 for a point).
    Q_INVOKABLE QVariantMap readPosition(const QString &kind, const QString &text) const;   // {ok, lat, lon, cell}
    Q_INVOKABLE QVariantList positionFormats(double lat, double lon) const;                // [{id, label, value, detail}]
    Q_INVOKABLE double freeSpaceLoss(double km, double hz) const;
    Q_INVOKABLE double fresnel(double hz, double d1Km, double d2Km) const;
    Q_INVOKABLE double horizon(double h1, double h2) const;
    Q_INVOKABLE double bulge(double d1Km, double d2Km) const;

    // Reception, exposure
    Q_INVOKABLE double nfToKelvin(double nf) const;
    Q_INVOKABLE double noiseFloor(double nf, double hz) const;
    Q_INVOKABLE double fieldLimit(double hz) const;
    Q_INVOKABLE double field(double eirpW, double m, double ground) const;
    Q_INVOKABLE double safeDistance(double eirpW, double hz, double ground) const;

    // Components, beacons
    Q_INVOKABLE double decodeR(const QString &marking) const;
    Q_INVOKABLE double decodeC(const QString &marking) const;
    Q_INVOKABLE QVariantList beaconsOnAir(double epochMs) const;          // [{hz, call, place, lat, lon}]
    Q_INVOKABLE QVariantList beaconList() const;
    Q_INVOKABLE QString utcTime(double epochMs, bool seconds) const;
};
