// SPDX-License-Identifier: GPL-3.0-or-later
// Reference values: the spreadsheet "formules.xls" and the worked examples of the F6GPX / F6KGL
// course (October 2026), manufacturer data sheets, and hand calculations.
#include "Database.h"
#include "Coordinates.h"
#include "Format.h"
#include "RadioMath.h"
#include "SearchEngine.h"
#include "UserStore.h"

#include <QFile>
#include <QTemporaryDir>
#include <QtTest>

#include <cmath>

using namespace radio;
using namespace Qt::StringLiterals;

static QByteArray difference(double actual, double expected)
{
    return QByteArray::number(actual, 'g', 12) + " instead of " + QByteArray::number(expected, 'g', 12);
}
#define NEAR(actual, expected, tolerance) \
    QVERIFY2(std::fabs((actual) - (expected)) <= (tolerance), difference(actual, expected).constData())

class TestHamMemo : public QObject
{
    Q_OBJECT

private slots:
    void spreadsheet()
    {
        NEAR(dbToPowerRatio(33), 1995.2623149688804, 1e-6);
        NEAR(powerRatioToDb(2.55), 4.065401804339551, 1e-9);
        NEAR(1 / seriesSum({1 / 2.5e-10, 1 / 1e-10}) * 1e11, 7.142857142857143, 1e-9);     // capacitors in series
        const Tuned t = tunedCircuit(1.26e-5, 3.96e-11, 40);
        NEAR(t.f, 7125039.332311213, 1e-3);
        NEAR(t.parallelZ, 7954.545454545454, 1e-6);
        // The sheet calls Z / R = 198.86 the Q factor. That is Q squared: see qualityFactor().
        NEAR(t.q * t.q, 198.86363636363635, 1e-9);
        NEAR(rcCutoff(250, 4e-10), 1591549.4309189534, 1e-3);
        NEAR(inductorReactance(3.18e6, 2.5e-5), 499.5132319207771, 1e-6);
        NEAR(capacitorReactance(3.18e6, 1e-10), 500.48724242734386, 1e-6);
        const double l = 500 / (2 * kPi * 14e6), c = 1 / (2 * kPi * 14e6 * 3);
        const Impedance z = rlcSeries(14e6, 100, l, c);
        NEAR(z.z, 506.96055073348657, 1e-6);
        NEAR(z.phaseDeg, 78.623573421001, 1e-6);
        const WireR w = wireResistance(3.76, 0.5e-3, 1.8e-8, 3.18e6);
        NEAR(w.depth, 3.7865423998172575e-05, 1e-12);
        // The spreadsheet's ring approximation gives 1.2311 ohm; exact Bessel solution (mpmath, 30 digits):
        NEAR(w.ac, 1.22885441765045, 1e-11);
        // The spreadsheet's rounded formula gives 25.17 uH; Nagaoka's exact coefficient (mpmath, 30 digits):
        NEAR(airCoilInductance(75, 0.8, 5), 2.492339034366832e-05, 1e-16);
        NEAR(airCoilTurns(2.492339034366832e-05, 0.8, 5), 75, 1e-9);
        // Nagaoka's table for 2r/l = 0.2, 1, 2 and 10, and the series and expansion used at the extremes.
        NEAR(nagaokaCoefficient(0.1, 1), 0.9201, 5e-5);
        NEAR(nagaokaCoefficient(0.5, 1), 0.6884, 5e-5);
        NEAR(nagaokaCoefficient(1, 1), 0.5255, 5e-5);
        NEAR(nagaokaCoefficient(5, 1), 0.2033, 5e-5);
        NEAR(nagaokaCoefficient(1e-4, 1) / (1 - 4 * 2e-4 / (3 * kPi)), 1, 1e-8);
        QVERIFY(std::fabs(nagaokaCoefficient(174.9, 1) / nagaokaCoefficient(175.1, 1) - 1) < 1e-3);
        // Exact AC / DC ratio of a round wire, either side of the switch from series to expansion.
        NEAR(skinRatio(1), 1.02049238885562, 1e-12);
        NEAR(skinRatio(5), 2.76810760073429, 1e-12);
        NEAR(skinRatio(100), 50.2509374374103, 1e-10);
        NEAR(skinRatio(0), 1, 1e-15);
    }

    void qualityFactor()
    {
        // Q = sqrt(L / C) / R, the formula of the course (annex, chapter 4).
        const Tuned t = tunedCircuit(1.26e-5, 3.96e-11, 40);
        NEAR(t.q, std::sqrt(318181.8181818182) / 40, 1e-9);
        NEAR(t.q, inductorReactance(t.f, 1.26e-5) / 40, 1e-6);
        NEAR(t.bandwidth, t.f / t.q, 1e-6);
    }

    void courseExamples()
    {
        // 50 W, 2 dB of cable, 8 dBd: 200 W ERP. 50 W, -2 + 12 dBi: 500 W EIRP.
        NEAR(radiated(50, 2, dbdToDbi(8)).erpWatts, 200, 1);
        NEAR(radiated(50, 2, 12).eirpWatts, 500, 1e-6);
        NEAR(radiated(50, 2, 12).eirpWatts / radiated(50, 2, 12).erpWatts, 1.6406, 1e-3);
        NEAR(wattsToDbm(4) - 30, 6.02, 0.01);
        NEAR(rhoToSwr(0.33), 1.985, 1e-3);
        NEAR(swrToRho(2), 1.0 / 3, 1e-9);
        NEAR(std::pow(swrToRho(3), 2), 0.25, 1e-9);
        NEAR(quarterWaveZ(50, 100), 70.7, 0.02);
        NEAR(piPad(20, 50).side, 61.11, 0.01);
        NEAR(piPad(20, 50).middle, 247.5, 0.01);
        NEAR(tPad(20, 50).side, 40.91, 0.01);
        NEAR(tPad(20, 50).middle, 10.10, 0.01);
        NEAR(wavelength(150e6), 2, 0.002);
        NEAR(fieldLimit(145e6), 28, 0);
        NEAR(fieldStrength(2000, 10) * fieldStrength(2000, 10) / 377, 1.6, 0.02);         // 1.6 W/m2 at 10 m
    }

    void ohmLaw()
    {
        struct { double u, i, r, p; } cases[] = {{13.8, 20, nan(), nan()}, {13.8, nan(), 0.69, nan()}, {13.8, nan(), nan(), 276},
                                                 {nan(), 20, 0.69, nan()}, {nan(), 20, nan(), 276}, {nan(), nan(), 0.69, 276}};
        for (const auto &c : cases) {
            const Ohm o = ohm(c.u, c.i, c.r, c.p);
            NEAR(o.u, 13.8, 1e-9);
            NEAR(o.i, 20, 1e-9);
            NEAR(o.r, 0.69, 1e-9);
            NEAR(o.p, 276, 1e-9);
        }
        QVERIFY(std::isnan(ohm(1, nan(), nan(), nan()).i));
        QVERIFY(std::isnan(ohm(1, 1, 1, nan()).p));
    }

    void levels()
    {
        NEAR(sToDbm(9, 0, false), -73, 0);
        NEAR(sToDbm(9, 20, true), -73, 0);
        NEAR(sToDbm(1, 0, false), -121, 0);
        NEAR(dbmToS(-85, false).s, 7, 1e-9);
        NEAR(dbmToS(-63, false).over, 10, 1e-9);
        NEAR(wattsToVolts(dbmToWatts(-73), 50) * 1e6, 50, 0.1);
        NEAR(voltsToDbuv(wattsToVolts(dbmToWatts(0), 50)), 107, 0.02);
        NEAR(noiseFloorDbm(0, 1), -174, 0.03);
        NEAR(noiseFigureToKelvin(3), 288.6, 0.1);
        NEAR(kelvinToNoiseFigure(290), 3.0103, 1e-4);
    }

    void lines()
    {
        // No extra loss at SWR 1; a lossless line adds none; known case: 3 dB line, SWR 3 at the load.
        NEAR(lineLossWithSwr(3, 1), 3, 1e-9);
        NEAR(lineLossWithSwr(0, 5), 0, 1e-9);
        const double a = std::pow(10, 0.3), g = 0.25;
        NEAR(lineLossWithSwr(3, 3), 10 * std::log10((a * a - g) / (a * (1 - g))), 1e-12);
        NEAR(lineLossWithSwr(3, 3), 3.96, 0.01);
        Database db;
        NEAR(db.cableLoss(u"Ecoflex 10"_s, 144e6), 4.9, 1e-6);         // SSB datasheet
        NEAR(db.cableLoss(u"LMR-400"_s, 432e6), 8.7, 0.1);
        NEAR(db.cableLoss(u"RG-58 C/U"_s, 7e6), 6.2 * std::sqrt(0.5), 1e-6);
        for (const QVariant &c : db.cables()) {                                          // never decreasing
            double last = 0;
            for (double f = 1e6; f < 3e9; f *= 1.3) {
                const double x = db.cableLoss(c.toMap()[u"name"_s].toString(), f);
                QVERIFY2(x > last, qPrintable(c.toMap()[u"name"_s].toString()));
                last = x;
            }
        }
    }

    void locators()
    {
        QCOMPARE(toLocator(43.855, 7.458), std::string("JN33ru"));
        QCOMPARE(toLocator(48.14666, 11.60833), std::string("JN58td"));                   // Munich
        QCOMPARE(toLocator(-34.91, -56.21166), std::string("GF15vc"));                    // Montevideo
        QCOMPARE(toLocator(0, 0), std::string("JJ00aa"));
        for (const char *l : {"JN33", "JN33RU", "AA00AA", "RR99XX", "JN18EU42"}) {
            const LatLon p = fromLocator(l);
            QVERIFY(p.ok);
            QCOMPARE(QString::fromStdString(toLocator(p.lat, p.lon, int(strlen(l)) / 2)).toUpper(), QString::fromLatin1(l));
        }
        for (const char *l : {"", "J", "JN3", "ZZ00", "JN33ZZ", "12AB", "JN33RU4"})
            QVERIFY(!fromLocator(l).ok);
        // Geodesics on WGS84, reference values from GeographicLib.
        NEAR(distanceKm(48.8566, 2.3522, 43.7102, 7.2620), 685.539647378, 1e-6);             // Paris - Nice
        NEAR(bearing(48.8566, 2.3522, 43.7102, 7.2620), 144.716313423, 1e-6);
        NEAR(distanceKm(-37.95103341666667, 144.4248678683333, -37.65282113888889, 143.9264955252778),
             54.972269870, 1e-6);                                                            // Vincenty's own example
        NEAR(bearing(-37.95103341666667, 144.4248678683333, -37.65282113888889, 143.9264955252778), 306.868160206, 1e-6);
        QVERIFY(std::isfinite(distanceKm(0, 0, 0.5, 179.7)));                               // nearly antipodal: sphere
        NEAR(bearing(0, 0, 0, 10), 90, 1e-9);
        NEAR(freeSpaceLoss(1, 1e9), 92.45, 0.01);
        NEAR(radioHorizonKm(20, 10), 4.12 * (std::sqrt(20.0) + std::sqrt(10.0)), 0.05);
        NEAR(fresnelRadius(1e9, 5, 5), 27.4, 0.1);
    }

    // Reference values: PROJ 9.8 (EPSG:326xx, 327xx, 32661, 32761, 2154, and 27572 through the IGN
    // grid gr3df97a), GeoTrans for MGRS, PyGeodesy for GARS, and the IGN DFCI layer for the corners.
    void coordinates()
    {
        using namespace geo;
        const double lat = 43.70312, lon = 7.2625;                                         // Nice
        Utm u = toUtm(lat, lon);
        QCOMPARE(u.zone, 32);
        QCOMPARE(u.band, 'T');
        NEAR(u.easting, 360003.7474101018, 1e-5);
        NEAR(u.northing, 4840366.744033024, 1e-5);
        QCOMPARE(formatUtm(u), std::string("32T 360004 4840367"));
        QCOMPARE(toMgrs(lat, lon), std::string("32T LP 60003 40366"));
        Plane p = toLambert93(lat, lon);
        NEAR(p.x, 1043492.8608219207, 1e-5);
        NEAR(p.y, 6298616.547064359, 1e-5);
        p = toLambert2e(lat, lon);
        NEAR(p.x, 997316.993555885, 1e-4);
        NEAR(p.y, 1868154.4337446154, 1e-4);
        QCOMPARE(toDfci(lat, lon), std::string("LD86K4.3"));
        QCOMPARE(toGars(lat, lon), std::string("375MD41"));
        QCOMPARE(QString::fromStdString(formatDecimal(lat, lon)), u"43.703120, 7.262500"_s);
        QCOMPARE(QString::fromStdString(formatMinutes(lat, lon)), u"43° 42,1872′ N 7° 15,7500′ E"_s);
        QCOMPARE(QString::fromStdString(formatSeconds(lat, -lon)), u"43° 42′ 11,23″ N 7° 15′ 45,00″ O"_s);

        // Norway, Svalbard, the southern hemisphere and both poles.
        u = toUtm(60.39, 5.32);                                                              // Bergen
        QCOMPARE(u.zone, 32);
        NEAR(u.easting, 297230.2202096259, 1e-5);
        NEAR(u.northing, 6700510.175253601, 1e-5);
        QCOMPARE(toMgrs(60.39, 5.32), std::string("32V KN 97230 00510"));
        u = toUtm(78.2232, 15.6267);                                                         // Longyearbyen
        QCOMPARE(u.zone, 33);
        NEAR(u.easting, 514278.71511326864, 1e-5);
        NEAR(u.northing, 8683355.469470505, 1e-5);
        u = toUtm(-33.8568, 151.2153);                                                       // Sydney
        QVERIFY(!u.north);
        NEAR(u.easting, 334900.56965226424, 1e-5);
        NEAR(u.northing, 6252288.752888294, 1e-5);
        QCOMPARE(toMgrs(-33.8568, 151.2153), std::string("56H LH 34900 52288"));
        u = toUtm(87.5, 135);
        QCOMPARE(u.zone, 0);
        QCOMPARE(u.band, 'Z');
        NEAR(u.easting, 2196294.1174411997, 1e-5);
        NEAR(u.northing, 2196294.1174411997, 1e-5);
        QCOMPARE(toMgrs(87.5, 135), std::string("Z BJ 96294 96294"));
        u = toUtm(-85, -60);
        QCOMPARE(u.band, 'A');
        NEAR(u.easting, 1518959.7883427655, 1e-5);
        NEAR(u.northing, 2277728.6956913387, 1e-5);
        QCOMPARE(toMgrs(-85, -60), std::string("A TQ 18959 77728"));
        p = toLambert93(48.3904, -4.4861);                                                   // Brest
        NEAR(p.x, 146632.9785275159, 1e-5);
        NEAR(p.y, 6836262.326655938, 1e-5);
        p = toLambert2e(48.3904, -4.4861);
        NEAR(p.x, 95208.80661964195, 1e-4);
        NEAR(p.y, 2398756.1619923473, 1e-4);
        QVERIFY(!toLambert93(40.4, -3.7).ok);                                                // Madrid
        QVERIFY(toDfci(40.4, -3.7).empty());

        // DFCI: corners of KD42F7 and LD86K4 in the IGN layer (Lambert 93), and the NTG 81 example.
        Position g = fromLambert2e(850000, 1834000);
        p = toLambert93(g.lat, g.lon);
        NEAR(p.x, 896048.09763106, 1e-3);
        NEAR(p.y, 6265769.77456925, 1e-3);
        g = fromLambert2e(996000, 1868000);
        p = toLambert93(g.lat, g.lon);
        NEAR(p.x, 1042175.99763189, 1e-3);
        NEAR(p.y, 6298473.70407241, 1e-3);
        g = parseDfci("KD46C3");
        p = toLambert2e(g.lat, g.lon);
        NEAR(p.x, 845000, 1e-3);
        NEAR(p.y, 1867000, 1e-3);
        for (const char *code : {"KD42F7.1", "KD42F7.2", "KD42F7.3", "KD42F7.4", "KD42F7.5", "AB00A0.4", "NC22B4.1", "DN44C2.3"}) {
            g = parseDfci(code);
            QVERIFY2(g.ok, code);
            QCOMPARE(toDfci(g.lat, g.lon), std::string(code));
        }
        QCOMPARE(parseDfci("kd 42 f7 5").cell, 500.0);
        for (const char *code : {"KD43F7", "KD42I7", "KD42F7.6", "KJ42F7", "KD4", "NN88L9.2"})
            QVERIFY2(!parseDfci(code).ok, code);

        // Readers: each format back to the position.
        auto near = [](const Position &q, double la, double lo, double metres) {
            return q.ok && std::hypot(q.lat - la, (q.lon - lo) * std::cos(la * 3.14159265358979 / 180)) * 111320 <= metres;
        };
        for (const char *text : {"43.70312, 7.2625", "43,70312 7,2625", "43,70312; 7,2625", "N 43° 42.1872' E 7° 15.75'",
                                 "43°42'11.232\"N 7°15'45\"E", "43 42 11.232 N 7 15 45 E", "7°15′45″ E, 43°42′11,232″ N",
                                 "43° 42,1872′ N 7° 15,7500′ E", "43 42.1872 7 15.75"})
            QVERIFY2(near(parseDegrees(text), lat, lon, 0.01), text);
        QVERIFY(near(parseDegrees("43 S 7 O"), -43, -7, 0.01));
        QVERIFY(near(parseDegrees("43,5 7,2"), 43.5, 7.2, 0.01));
        QVERIFY(near(parseDegrees("43,7"), 43, 7, 0.01));
        for (const char *text : {"", "43", "91 7", "43 61 7 1", "-43 S 7 E", "43.5 42 7 15", "43 N 7 N", "abc"})
            QVERIFY2(!parseDegrees(text).ok, text);
        QVERIFY(near(parseUtm("32T 360004 4840367"), lat, lon, 1));
        QVERIFY(near(parseUtm("utm 32 T 360004mE 4840367mN"), lat, lon, 1));
        QVERIFY(near(parseUtm("32N 360004 4840367"), lat, lon, 1));                         // N: band or hemisphere
        QVERIFY(parseUtm("32S 360004 4840367").lat < 0);                                   // S: southern hemisphere here
        QVERIFY(near(parseUtm("Z 2196294 2196294"), 87.5, 135, 1));
        for (const char *text : {"32X 360004 4840367", "32T 360004", "61T 360004 4840367", "T 360004 4840367"})
            QVERIFY2(!parseUtm(text).ok, text);
        QVERIFY(near(parseMgrs("32T LP 60003 40366"), lat, lon, 1));
        QVERIFY(near(parseMgrs("32tlp6000340366"), lat, lon, 1));
        QVERIFY(near(parseMgrs("56H LH 34900 52288"), -33.8568, 151.2153, 1));
        QVERIFY(near(parseMgrs("A TQ 18959 77728"), -85, -60, 1));
        QCOMPARE(parseMgrs("32T LP 600 403").cell, 50.0);
        for (const char *text : {"32U LP 60003 40366", "32T LP 6000 403", "32T LI 60003 40366", "32T"})
            QVERIFY2(!parseMgrs(text).ok, text);
        Plane q = parsePlane("X 1043492,86 Y 6298616,55");
        QVERIFY(q.ok);
        NEAR(q.x, 1043492.86, 1e-6);
        q = parsePlane("1043.49 6298.62");
        NEAR(q.y, 6298620, 1e-6);
        QVERIFY(near(fromLambert93(1043492.8608219207, 6298616.547064359), lat, lon, 1e-5));
        QVERIFY(near(fromLambert2e(997316.993555885, 1868154.4337446154), lat, lon, 1e-3));    // heights dropped, as PROJ
        QVERIFY(!fromLambert93(0, 0).ok);
        QVERIFY(near(parseGars("375MD41"), 43.7083333333, 7.2916666667, 0.01));
        QCOMPARE(toGars(0.01, 0.01), std::string("361HN37"));
        QVERIFY(!parseGars("721HN").ok);
        QVERIFY(!parseGars("361HN50").ok);
    }

    void exposure()
    {
        NEAR(fieldLimit(0.5e6), 87, 0);
        NEAR(fieldLimit(4e6), 43.5, 1e-9);
        NEAR(fieldLimit(900e6), 41.25, 1e-9);
        NEAR(fieldLimit(2.4e9), 61, 0);
        const double d = safeDistance(500, 145e6);
        NEAR(d, std::sqrt(15000.0) / 28, 1e-9);
        NEAR(fieldStrength(500, d), 28, 1e-9);
    }

    void markings()
    {
        struct { const char *text; double ohms; } r[] = {{"472", 4700}, {"4701", 4700}, {"4K7", 4700}, {"4k7", 4700}, {"R22", .22}, {"1R0", 1}, {"1M0", 1e6},
                                                         {"01A", 100}, {"38C", 24300}, {"92Z", .887}, {"04A", 107}, {"60A", 412}, {"01C", 10000}, {"4,7k", 4700}};
        for (const auto &c : r)
            NEAR(decodeResistor(c.text), c.ohms, c.ohms * 1e-9);
        struct { const char *text; double farads; } k[] = {{"104", 1e-7}, {"4n7", 4.7e-9}, {"p33", .33e-12}, {"33p", 33e-12}, {"330n", 330e-9}, {"3µ3", 3.3e-6}, {"229", 2.2e-12}, {"10", 10e-12}};
        for (const auto &c : k)
            NEAR(decodeCapacitor(c.text), c.farads, c.farads * 1e-9);
        for (const char *bad : {"", "ABC", "97A", "4K7K", "12345"})
            QVERIFY2(std::isnan(decodeResistor(bad)), bad);
    }

    void beaconSchedule()
    {
        // NCDXF table: at 00:00 UTC 4U1UN is on 14.100; ten seconds later it moves to 18.110.
        QCOMPARE(beaconOnAir(0, 0), 0);
        QCOMPARE(beaconOnAir(1, 10), 0);
        QCOMPARE(beaconOnAir(4, 40), 0);
        QCOMPARE(beaconOnAir(0, 10), 1);
        QCOMPARE(beaconOnAir(1, 0), 17);
        QCOMPARE(QByteArray(beacons()[14].call), QByteArray("CS3B"));
        QCOMPARE(beaconOnAir(0, 140), 14);                                                 // CS3B at 2:20
    }

    void yagi()
    {
        for (const Yagi &y : yagiDesigns()) {
            QCOMPARE(int(y.directors.size()) + 2, y.elements);
            NEAR(y.reflectorSpacing + y.directorSpacing * double(y.directors.size()), y.boom, 1e-9);
        }
    }

    void numbers()
    {
        NEAR(format::parse(u"14,2"_s), 14.2, 1e-12);
        NEAR(format::parse(u" 1 250.5 "_s), 1250.5, 1e-12);
        NEAR(format::parse(u"150e6"_s), 150e6, 0);
        NEAR(format::parse(u"\u221273"_s), -73, 0);
        for (const char *bad : {"", "abc", "1,2,3", "-", "1e999"})
            QVERIFY2(std::isnan(format::parse(QString::fromLatin1(bad))), bad);
        QCOMPARE(format::number(1234.5678), u"1235"_s);
        QCOMPARE(format::number(12345.6, 6), u"12\u00a0345,6"_s);
        QCOMPARE(format::number(0.00254, 2), u"0,0025"_s);
        QCOMPARE(format::si(4700, u"Ω"_s), u"4,7\u00a0kΩ"_s);
        QCOMPARE(format::si(999.96, u"Ω"_s), u"1\u00a0kΩ"_s);
        QCOMPARE(format::si(3.3e-10, u"F"_s), u"330\u00a0pF"_s);
        QCOMPARE(format::si(-0.5, u"V"_s), u"\u2212500\u00a0mV"_s);
        QCOMPARE(format::frequency(14.074e6), u"14,074\u00a0MHz"_s);
        QCOMPARE(format::frequency(7038600), u"7,0386\u00a0MHz"_s);
        QCOMPARE(format::frequency(446006250), u"446,00625\u00a0MHz"_s);
        QCOMPARE(format::frequency(135700), u"135,7\u00a0kHz"_s);
        QCOMPARE(format::range(1.24e9, 1.3e9), u"1240 à 1300\u00a0MHz"_s);
        QCOMPARE(format::range(24e9, 24.05e9), u"24,00 à 24,05\u00a0GHz"_s);
        QCOMPARE(format::range(5351500, 5366500), u"5,3515 à 5,3665\u00a0MHz"_s);
        QCOMPARE(format::fold(u"Éléments À bord"_s), u"elements a bord"_s);
    }

    // The French limits, against the table of the course (page 18).
    void frenchBands_data()
    {
        QTest::addColumn<QString>("zone");
        QTest::addColumn<QString>("band");
        QTest::addColumn<QString>("expected");
        auto row = [](const char *zone, const char *band, const char *expected) {
            QTest::addRow("%s %s", zone, band) << QString::fromLatin1(zone) << QString::fromLatin1(band) << QString::fromLatin1(expected);
        };
        const char *met = "FR-MET", *ant = "FR-ANT", *pyf = "FR-PYF", *ncl = "FR-NCL";
        row(met, "2200m", "135700-137800C"); row(met, "630m", "472000-479000C");
        row(met, "160m", "1810000-1850000A"); row(ant, "160m", "1800000-1850000A 1850000-2000000B");
        row(pyf, "160m", "1810000-1830000B 1830000-1850000A 1850000-2000000B"); row(ncl, "160m", "1830000-1850000A 1850000-2000000B");
        row(met, "80m", "3500000-3800000B"); row(ant, "80m", "3500000-3750000A 3750000-4000000B"); row(pyf, "80m", "3500000-3900000B");
        row(met, "60m", "5351500-5366500C"); row(met, "40m", "7000000-7200000A"); row(ant, "40m", "7000000-7300000A"); row(ncl, "40m", "7000000-7200000A");
        row(met, "30m", "10100000-10150000C"); row(met, "20m", "14000000-14350000A"); row(met, "17m", "18068000-18168000A");
        row(met, "15m", "21000000-21450000A"); row(met, "12m", "24890000-24990000A"); row(met, "10m", "28000000-29700000A");
        row(met, "6m", "50000000-52000000C"); row(ant, "6m", "50000000-54000000A"); row(pyf, "6m", "50000000-54000000A");
        row(met, "4m", ""); row(met, "2m", "144000000-146000000A"); row(ant, "2m", "144000000-146000000A 146000000-148000000A");
        row(ncl, "2m", "144000000-146000000A 146000000-148000000B"); row(met, "1.35m", ""); row(ant, "1.35m", "220000000-225000000B"); row(pyf, "1.35m", "");
        row(met, "70cm", "430000000-434000000C 434000000-440000000B"); row(ant, "70cm", "430000000-440000000C"); row(pyf, "70cm", "430000000-440000000C");
        row(met, "23cm", "1240000000-1300000000C"); row(met, "13cm", "2300000000-2450000000C"); row(met, "9cm", ""); row(ant, "9cm", "3300000000-3500000000C");
        row(met, "6cm", "5650000000-5850000000C"); row(ant, "6cm", "5650000000-5925000000C"); row(ncl, "6cm", "5650000000-5850000000C");
        row(met, "3cm", "10000000000-10450000000C 10450000000-10500000000D"); row(met, "1.2cm", "24000000000-24050000000A 24050000000-24250000000C");
        row(met, "6mm", "47000000000-47200000000A"); row(met, "4mm", "76000000000-77500000000C 77500000000-78000000000A 78000000000-81500000000C");
        row(ncl, "4mm", "76000000000-77500000000C 77500000000-78000000000A 78000000000-81000000000C"); row(met, "2.4mm", "122250000000-123000000000C");
        row(met, "2mm", "134000000000-136000000000A 136000000000-141000000000C"); row(met, "1.2mm", "241000000000-248000000000C 248000000000-250000000000A");
    }
    void frenchBands()
    {
        QFETCH(QString, zone);
        QFETCH(QString, band);
        QFETCH(QString, expected);
        static Database db;
        QStringList got;
        for (const QVariant &s : db.band(band, zone)[u"segments"_s].toList()) {
            const QVariantMap m = s.toMap();
            got << u"%1-%2%3"_s.arg(m[u"a"_s].toDouble(), 0, 'f', 0).arg(m[u"b"_s].toDouble(), 0, 'f', 0).arg(m[u"status"_s].toString());
        }
        QCOMPARE(got.join(u' '), expected);
    }

    void bandCount()
    {
        Database db;
        // 27 bands in the French table, of which 1.35 m and 9 cm are closed in Region 1.
        QCOMPARE(db.bands(u"FR-MET"_s).size(), 25);
        QCOMPARE(db.bands(u"FR-ANT"_s).size(), 27);
        QCOMPARE(db.bands(u"FR-PYF"_s).size(), 26);
    }

    void powerRules()
    {
        Database db;
        const QString f = u"FR-MET"_s;
        QCOMPARE(db.powerLimit(136e3, f)[u"eirp"_s].toDouble(), 1.0);
        QCOMPARE(db.powerLimit(475e3, f)[u"eirp"_s].toDouble(), 1.0);
        QCOMPARE(db.powerLimit(5.36e6, f)[u"eirp"_s].toDouble(), 15.0);
        QCOMPARE(db.powerLimit(14.1e6, f)[u"watts"_s].toDouble(), 500.0);
        QCOMPARE(db.powerLimit(28.5e6, f)[u"watts"_s].toDouble(), 250.0);
        QCOMPARE(db.powerLimit(50.1e6, f)[u"watts"_s].toDouble(), 120.0);
        QCOMPARE(db.powerLimit(145e6, f)[u"watts"_s].toDouble(), 120.0);
        QVERIFY(db.powerLimit(14.1e6, u"ITU-1"_s).isEmpty());
        QCOMPARE(db.powerLimit(5.36e6, u"ITU-1"_s)[u"eirp"_s].toDouble(), 15.0);
    }

    // Every band plan covers its band without a hole, in each region's French and ITU zones.
    void bandPlans()
    {
        Database db;
        for (const QVariant &z : db.zones()) {
            const QString zone = z.toMap()[u"id"_s].toString();
            for (const QVariant &b : db.bands(zone)) {
                const QVariantMap band = b.toMap();
                const QVariantList plan = db.plan(band[u"id"_s].toString(), zone);
                if (plan.isEmpty()) {
                    QVERIFY2(band[u"a"_s].toDouble() > 2e9, qPrintable(zone + u' ' + band[u"name"_s].toString()));
                    continue;
                }
                const QString where = zone + u' ' + band[u"name"_s].toString();
                QVERIFY2(plan.first().toMap()[u"a"_s].toDouble() <= band[u"a"_s].toDouble(), qPrintable(where));
                QVERIFY2(plan.last().toMap()[u"b"_s].toDouble() >= band[u"b"_s].toDouble(), qPrintable(where));
            }
        }
    }

    void describe()
    {
        Database db;
        const QVariantMap a = db.describe(145.5e6, u"FR-MET"_s);
        QVERIFY(a[u"allowed"_s].toBool());
        QCOMPARE(a[u"band"_s].toString(), u"2m"_s);
        QCOMPARE(a[u"cat"_s].toString(), u"fm"_s);
        QVERIFY(!db.describe(146.5e6, u"FR-MET"_s)[u"allowed"_s].toBool());
        QVERIFY(db.describe(146.5e6, u"FR-ANT"_s)[u"allowed"_s].toBool());
        QVERIFY(!db.describe(7.25e6, u"FR-PYF"_s)[u"allowed"_s].toBool());
        QVERIFY(!db.describe(70.2e6, u"FR-MET"_s)[u"allowed"_s].toBool());
    }

    void callsigns_data()
    {
        QTest::addColumn<QString>("call");
        QTest::addColumn<QString>("prefix");
        const char *rows[][2] = {{"F6KGL", "F"}, {"TM9A", "F"}, {"TK5XX", "TK"}, {"FG4ZAA", "FG"}, {"FR5AA", "FR"}, {"FO/F6KGL", "FO"}, {"F6KGL/P", "F"}, {"F6KGL/13", "F"},
                                 {"DL1ABC", "DL"}, {"G4XYZ", "G"}, {"GM3ABC", "GM"}, {"JA1ABC", "JA"}, {"K1ABC", "K"}, {"VE3XYZ", "VE"}, {"3A2MD", "3A"}, {"HB9ABC", "HB"},
                                 {"HB0ABC", "HB0"}, {"EA8AB", "EA8"}, {"9A1AA", "9A"}, {"F/DL1ABC", "F"}, {"DL1ABC/MM", ""}, {"", ""}, {"f4abc", "F"}};
        for (const auto &r : rows)
            QTest::addRow("%s", *r[0] ? r[0] : "empty") << QString::fromLatin1(r[0]) << QString::fromLatin1(r[1]);
    }
    void callsigns()
    {
        QFETCH(QString, call);
        QFETCH(QString, prefix);
        static Database db;
        QCOMPARE(db.callsign(call)[u"prefix"_s].toString(), prefix);
    }

    void searchFrequencies()
    {
        NEAR(SearchEngine::parseFrequency(u"145.500"_s), 145.5e6, 1);
        NEAR(SearchEngine::parseFrequency(u"145,500"_s), 145.5e6, 1);
        NEAR(SearchEngine::parseFrequency(u"14074"_s), 14.074e6, 1);
        NEAR(SearchEngine::parseFrequency(u"7038.6"_s), 7.0386e6, 1);
        NEAR(SearchEngine::parseFrequency(u"7,1 MHz"_s), 7.1e6, 1);
        NEAR(SearchEngine::parseFrequency(u"136 kHz"_s), 136e3, 1);
        NEAR(SearchEngine::parseFrequency(u"1296.2"_s), 1296.2e6, 1);
        NEAR(SearchEngine::parseFrequency(u"2320"_s), 2320e6, 1);
        NEAR(SearchEngine::parseFrequency(u"10 GHz"_s), 10e9, 1);
        QVERIFY(std::isnan(SearchEngine::parseFrequency(u"QSY"_s)));
        QVERIFY(std::isnan(SearchEngine::parseFrequency(u"JN33"_s)));
    }

    void search_data()
    {
        QTest::addColumn<QString>("query");
        QTest::addColumn<QString>("target");
        QTest::addColumn<QString>("text");
        const char *rows[][3] = {{"145.500", "band:2m", "Bande 2 m"}, {"14074", "band:20m", "Bande 20 m"}, {"QSY", "qcode", "Changement de fréquence"}, {"qrz", "qcode", "Vous êtes appelé par"},
                                 {"JN33RU", "locator", "Locator"}, {"JA1ABC", "dxcc", "Japon"}, {"japon", "dxcc", "Japon"}, {"J3E", "emission", "BLU, téléphonie"}, {"dipole", "wireant", "Antennes filaires"},
                                 {"smetre", "smeter", "S-mètre"}, {"s-mètre", "smeter", "S-mètre"}, {"code morse", "morse", "Code Morse"}, {"tore", "toroid", "Tores"}, {"canal e", "distress", "Canal E, secours en montagne"}};
        for (const auto &r : rows)
            QTest::addRow("%s", r[0]) << QString::fromUtf8(r[0]) << QString::fromUtf8(r[1]) << QString::fromUtf8(r[2]);
    }
    void search()
    {
        QFETCH(QString, query);
        QFETCH(QString, target);
        QFETCH(QString, text);
        static Database db;
        static SearchEngine engine;
        engine.setProperty("database", QVariant::fromValue(&db));
        const QVariantList r = engine.search(query, u"FR-MET"_s);
        QVERIFY(!r.isEmpty());
        QCOMPARE(r.first().toMap()[u"target"_s].toString(), target);
        QVERIFY2(r.first().toMap()[u"title"_s].toString().startsWith(text), qPrintable(r.first().toMap()[u"title"_s].toString()));
    }

    void pagesAndSheets()
    {
        Database db;
        for (const QVariant &p : db.pages()) {
            const QVariantMap m = p.toMap();
            QVERIFY(!m[u"title"_s].toString().isEmpty());
            QVERIFY(m.contains(u"sheet"_s) != m.contains(u"qml"_s));
            if (m.contains(u"sheet"_s))
                QVERIFY(!db.sheet(m[u"sheet"_s].toString())[u"sections"_s].toList().isEmpty());
        }
        QCOMPARE(db.countries({}).size(), 346);
        QCOMPARE(db.tones()[u"ctcss"_s].toList().size(), 50);
        QCOMPARE(db.tones()[u"dcs"_s].toList().size(), 104);
    }

    void userData()
    {
        QTemporaryDir dir;
        const QString file = dir.filePath(u"sub/store.json"_s);
        {
            UserStore s(file);
            QCOMPARE(s.zone(), u"FR-MET"_s);
            s.setZone(u"FR-PYF"_s);
            s.setLocator(u" JN33 "_s);
            s.toggleFavorite(u"qcode"_s);
            s.saveProfile({{u"name"_s, u"Mobile"_s}, {u"power"_s, u"50"_s}});
            s.saveProfile({{u"name"_s, u"Mobile"_s}, {u"power"_s, u"20"_s}});
            const QString id = s.saveNote({{u"title"_s, u"Relais"_s}, {u"hz"_s, 145.7e6}});
            QVERIFY(!id.isEmpty());
        }
        UserStore s(file);
        QCOMPARE(s.zone(), u"FR-PYF"_s);
        QCOMPARE(s.locator(), u"JN33"_s);
        QCOMPARE(s.favorites(), QStringList{u"qcode"_s});
        QCOMPARE(s.profiles().size(), 1);
        QCOMPARE(s.profiles().first().toMap()[u"power"_s].toString(), u"20"_s);
        QCOMPARE(s.notes().size(), 1);

        const QUrl copy = QUrl::fromLocalFile(dir.filePath(u"copy.json"_s));
        QCOMPARE(s.exportTo(copy), QString());
        UserStore other(dir.filePath(u"other.json"_s));
        other.saveNote({{u"title"_s, u"Autre"_s}});
        QCOMPARE(other.importFrom(copy), QString());
        QCOMPARE(other.notes().size(), 2);
        QCOMPARE(other.importFrom(copy), QString());                                       // twice: no duplicate
        QCOMPARE(other.notes().size(), 2);
        QCOMPARE(other.zone(), u"FR-MET"_s);                                               // settings stay local

        QFile bad(dir.filePath(u"bad.json"_s));
        QVERIFY(bad.open(QIODevice::WriteOnly) && bad.write("{\"a\":1}") > 0);
        bad.close();
        QVERIFY(!other.importFrom(QUrl::fromLocalFile(bad.fileName())).isEmpty());

        QFile broken(dir.filePath(u"broken.json"_s));
        QVERIFY(broken.open(QIODevice::WriteOnly) && broken.write("{ not json") > 0);
        broken.close();
        QTest::ignoreMessage(QtWarningMsg, QRegularExpression(u"is damaged"_s));
        UserStore damaged(broken.fileName());
        QVERIFY(QFile::exists(broken.fileName() + u".damaged"_s));
    }
};

QTEST_GUILESS_MAIN(TestHamMemo)
#include "tst_hammemo.moc"
