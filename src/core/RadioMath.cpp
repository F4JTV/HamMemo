// SPDX-License-Identifier: GPL-3.0-or-later
#include "RadioMath.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <complex>
#include <limits>

namespace radio {

double nan() { return std::numeric_limits<double>::quiet_NaN(); }
bool positive(double v) { return std::isfinite(v) && v > 0; }
static double rad(double d) { return d * kPi / 180; }
static double deg(double r) { return r * 180 / kPi; }

// --- Decibels ------------------------------------------------------------------------------------
double dbToPowerRatio(double db) { return std::pow(10, db / 10); }
double powerRatioToDb(double r) { return positive(r) ? 10 * std::log10(r) : nan(); }
double dbToVoltageRatio(double db) { return std::pow(10, db / 20); }
double voltageRatioToDb(double r) { return positive(r) ? 20 * std::log10(r) : nan(); }
double dbiToDbd(double v) { return v - kDipoleGain; }
double dbdToDbi(double v) { return v + kDipoleGain; }
double wattsToDbm(double w) { return positive(w) ? 10 * std::log10(w) + 30 : nan(); }
double dbmToWatts(double dbm) { return std::pow(10, (dbm - 30) / 10); }
double wattsToVolts(double w, double r) { return w >= 0 && positive(r) ? std::sqrt(w * r) : nan(); }
double voltsToWatts(double v, double r) { return positive(r) ? v * v / r : nan(); }
double voltsToDbuv(double v) { return positive(v) ? 20 * std::log10(v) + 120 : nan(); }
double dbuvToVolts(double d) { return std::pow(10, (d - 120) / 20); }

// --- S meter -------------------------------------------------------------------------------------
double sToDbm(double s, double over, bool vhf)
{
    return (vhf ? -93.0 : -73.0) - 6 * (9 - s) + over;
}

SReading dbmToS(double dbm, bool vhf)
{
    const double d = dbm - (vhf ? -93.0 : -73.0);
    if (d >= 0)
        return {9, d};
    return {std::max(0.0, 9 + d / 6), 0};
}

// --- Radiated power ------------------------------------------------------------------------------
Radiated radiated(double tx, double loss, double gainDbi)
{
    if (!positive(tx) || !std::isfinite(loss) || !std::isfinite(gainDbi))
        return {nan(), nan(), nan(), nan()};
    const double ant = tx * dbToPowerRatio(-loss);
    return {ant, ant * dbToPowerRatio(dbiToDbd(gainDbi)), ant * dbToPowerRatio(gainDbi), gainDbi - loss};
}

double wavelength(double hz) { return positive(hz) ? kC / hz : nan(); }

// --- Electricity ---------------------------------------------------------------------------------
Ohm ohm(double u, double i, double r, double p)
{
    const bool U = positive(u), I = positive(i), R = positive(r), P = positive(p);
    if (int(U) + int(I) + int(R) + int(P) != 2)
        return {nan(), nan(), nan(), nan()};
    if (U && I) return {u, i, u / i, u * i};
    if (U && R) return {u, u / r, r, u * u / r};
    if (U && P) return {u, p / u, u * u / p, p};
    if (I && R) return {i * r, i, r, r * i * i};
    if (I && P) return {p / i, i, p / (i * i), p};
    return {std::sqrt(p * r), std::sqrt(p / r), r, p};
}

double seriesSum(const std::vector<double> &v)
{
    double s = 0;
    for (double x : v)
        s += positive(x) ? x : 0;
    return s > 0 ? s : nan();
}

double parallelSum(const std::vector<double> &v)
{
    double s = 0;
    for (double x : v)
        s += positive(x) ? 1 / x : 0;
    return s > 0 ? 1 / s : nan();
}

double inductorReactance(double f, double l) { return positive(f) && positive(l) ? 2 * kPi * f * l : nan(); }
double capacitorReactance(double f, double c) { return positive(f) && positive(c) ? 1 / (2 * kPi * f * c) : nan(); }
double resonantFrequency(double l, double c) { return positive(l) && positive(c) ? 1 / (2 * kPi * std::sqrt(l * c)) : nan(); }

static double otherReactive(double f, double x)
{
    if (!positive(f) || !positive(x))
        return nan();
    const double w = 2 * kPi * f;
    return 1 / (w * w * x);
}
double resonantInductance(double f, double c) { return otherReactive(f, c); }
double resonantCapacitance(double f, double l) { return otherReactive(f, l); }

Tuned tunedCircuit(double l, double c, double r)
{
    const double f = resonantFrequency(l, c);
    if (!positive(f) || !positive(r))
        return {f, nan(), nan(), nan()};
    const double q = std::sqrt(l / c) / r;
    return {f, q, f / q, l / (r * c)};
}

Impedance rlcSeries(double f, double r, double l, double c)
{
    const double xl = positive(l) ? inductorReactance(f, l) : 0;
    const double xc = positive(c) ? capacitorReactance(f, c) : 0;
    if (!positive(f) || !(r >= 0))
        return {nan(), nan(), nan(), nan(), nan()};
    const double x = xl - xc;
    return {xl, xc, x, std::hypot(r, x), deg(std::atan2(x, r))};
}

double rcCutoff(double r, double c) { return capacitorReactance(r, c); }        // same form: 1/(2 pi R C)
double rlCutoff(double r, double l) { return positive(r) && positive(l) ? r / (2 * kPi * l) : nan(); }

Pad piPad(double db, double z)
{
    if (!positive(db) || !positive(z))
        return {nan(), nan()};
    const double a = dbToVoltageRatio(db);
    return {z * (a + 1) / (a - 1), z * (a * a - 1) / (2 * a)};
}

Pad tPad(double db, double z)
{
    if (!positive(db) || !positive(z))
        return {nan(), nan()};
    const double a = dbToVoltageRatio(db);
    return {z * (a - 1) / (a + 1), 2 * z * a / (a * a - 1)};
}

double skinDepth(double f, double rho, double mur)
{
    return positive(f) && positive(rho) && positive(mur) ? std::sqrt(rho / (kPi * f * kMu0 * mur)) : nan();
}

// AC over DC resistance of an isolated straight round wire, exact solution of the field equation:
// Re[(z/2) J0(z) / J1(z)] with z = (1 - j) a / delta, a the radius.
double skinRatio(double radiusOverDepth)
{
    using C = std::complex<double>;
    const double x = radiusOverDepth;
    if (!(x >= 0) || !std::isfinite(x))
        return nan();
    const C z(x, -x);
    C ratio;                                       // J0(z) / J1(z)
    if (std::abs(z) < 25) {
        // Power series; terms peak near k = |z|/2, so a double keeps 12 digits up to |z| = 25.
        const C q = z * z / 4.0;
        C t0 = 1.0, s0 = 1.0, t1 = z / 2.0, s1 = t1;
        for (int k = 1; k < 200; ++k) {
            t0 *= -q / double(k * k);
            t1 *= -q / double(k * (k + 1));
            s0 += t0;
            s1 += t1;
            if (std::abs(t0) < 1e-18 * std::abs(s0) && std::abs(t1) < 1e-18 * std::abs(s1))
                break;
        }
        if (std::abs(s1) == 0)
            return 1;
        ratio = s0 / s1;
    } else {
        // Hankel expansions J_n ~ P cos(chi) - Q sin(chi); with Im(z) << 0, tan(chi0) = -j to machine precision,
        // so J0/J1 = (P0 + j Q0) / (Q1 - j P1).
        auto pq = [&](double n, C &p, C &qq) {
            const double mu = 4 * n * n;
            C term = 1.0;
            p = 1.0;
            qq = 0.0;
            for (int k = 1; k < 30; ++k) {
                const C next = term * (mu - double((2 * k - 1) * (2 * k - 1))) / (double(k) * 8.0 * z);
                if (std::abs(next) > std::abs(term))       // asymptotic series: stop at the smallest term
                    break;
                term = next;
                const int m = k % 4;                       // k odd: Q, k even: P, signs + - - + ...
                if (k % 2)
                    qq += (m == 1 ? 1.0 : -1.0) * term;
                else
                    p += (m == 2 ? -1.0 : 1.0) * term;
                if (std::abs(term) < 1e-18)
                    break;
            }
        };
        C p0, q0, p1, q1;
        pq(0, p0, q0);
        pq(1, p1, q1);
        const C j(0, 1);
        ratio = (p0 + j * q0) / (q1 - j * p1);
    }
    return std::real(z / 2.0 * ratio);
}

WireR wireResistance(double len, double dia, double rho, double f, double mur)
{
    if (!positive(len) || !positive(dia) || !positive(rho))
        return {nan(), nan(), nan()};
    const double dc = rho * len / (kPi * dia * dia / 4);
    const double depth = skinDepth(f, rho, mur);
    if (!positive(depth))
        return {dc, nan(), nan()};
    // Magnetic wire: the internal inductance changes with mu_r but the loss ratio keeps the same form.
    return {dc, dc * skinRatio(dia / 2 / depth), depth};
}

// --- Coils ---------------------------------------------------------------------------------------
// Complete elliptic integrals of the first and second kind, modulus k, by the arithmetic-geometric mean.
static void ellipticKE(double k, double &K, double &E)
{
    double a = 1, b = std::sqrt(1 - k * k), c = k, sum = c * c / 2, weight = 0.5;
    for (int i = 0; i < 40 && c > 1e-17; ++i) {
        const double an = (a + b) / 2;
        c = (a - b) / 2;
        b = std::sqrt(a * b);
        a = an;
        weight *= 2;
        sum += weight * c * c;
    }
    K = kPi / (2 * a);
    E = K * (1 - sum);
}

double nagaokaCoefficient(double radius, double length)
{
    if (!positive(radius) || !positive(length))
        return nan();
    const double x = 2 * radius / length;
    if (x < 1e-3)                                  // long coil: series (1e-20 here)
        return 1 - 4 * x / (3 * kPi) + x * x / 8 - x * x * x * x / 64;
    const double d2 = 4 * radius * radius;
    const double k = std::sqrt(d2 / (d2 + length * length));
    const double kp = length / std::sqrt(d2 + length * length);
    if (x > 350) {
        // Very short coil: E - k cancels, so K and E - 1 come from their expansions in k' (1e-11 here).
        const double lg = std::log(4 / kp), kp2 = kp * kp;
        const double K = lg + kp2 / 4 * (lg - 1) + 9 * kp2 * kp2 / 64 * (lg - 7.0 / 6);
        const double eMinus1 = kp2 / 2 * (lg - 0.5) + 3 * kp2 * kp2 / 16 * (lg - 13.0 / 12);
        return 4 / (3 * kPi * kp) * (kp2 / (k * k) * (K - 1 - eMinus1) + eMinus1 + kp2 / (1 + k));
    }
    double K, E;
    ellipticKE(k, K, E);
    return 4 / (3 * kPi * kp) * (kp * kp / (k * k) * (K - E) + E - k);
}

// Single-layer solenoid treated as a current sheet: L = mu0 pi r^2 N^2 K / l (Nagaoka, 1909).
double airCoilInductance(double n, double r, double l)
{
    if (!positive(n) || !positive(r) || !positive(l))
        return nan();
    const double rm = r / 100, lm = l / 100;
    return kMu0 * kPi * rm * rm * n * n * nagaokaCoefficient(rm, lm) / lm;
}
double airCoilTurns(double h, double r, double l)
{
    if (!positive(h) || !positive(r) || !positive(l))
        return nan();
    return std::sqrt(h / airCoilInductance(1, r, l));
}
double toroidInductance(double n, double al) { return positive(n) && positive(al) ? al * 1e-9 * n * n : nan(); }
double toroidTurns(double h, double al) { return positive(h) && positive(al) ? std::sqrt(h / (al * 1e-9)) : nan(); }

// --- Lines ---------------------------------------------------------------------------------------
double swrToRho(double s) { return std::isfinite(s) && s >= 1 ? (s - 1) / (s + 1) : nan(); }
double rhoToSwr(double r) { return r >= 0 && r < 1 ? (1 + r) / (1 - r) : nan(); }
double returnLossToRho(double db) { return db >= 0 ? std::pow(10, -db / 20) : nan(); }
double rhoToReturnLoss(double r) { return r > 0 && r <= 1 ? -20 * std::log10(r) : nan(); }
double mismatchLoss(double r) { return r >= 0 && r < 1 ? -10 * std::log10(1 - r * r) : nan(); }

double lossPer100m(const std::vector<LossPoint> &pts, double mhz)
{
    if (pts.empty() || !positive(mhz))
        return nan();
    // Below the first point conductor loss dominates: square root of frequency.
    if (mhz <= pts.front().first || pts.size() == 1)
        return pts.front().second * std::sqrt(mhz / pts.front().first);
    // Straight lines on a log-log chart, the last one being extended upwards.
    std::size_t i = 1;
    while (i + 1 < pts.size() && mhz > pts[i].first)
        ++i;
    const auto [f1, a1] = pts[i - 1];
    const auto [f2, a2] = pts[i];
    const double slope = std::log(a2 / a1) / std::log(f2 / f1);
    return a1 * std::pow(mhz / f1, slope);
}

double lineLossWithSwr(double matchedDb, double swr)
{
    const double rho = swrToRho(swr);
    if (!(matchedDb >= 0) || !std::isfinite(rho) || rho >= 1)
        return nan();
    const double a = dbToPowerRatio(matchedDb), g = rho * rho;
    return 10 * std::log10((a * a - g) / (a * (1 - g)));
}

double quarterWaveZ(double a, double b) { return positive(a) && positive(b) ? std::sqrt(a * b) : nan(); }

// --- Yagi ----------------------------------------------------------------------------------------
const std::vector<Yagi> &yagiDesigns()
{
    static const std::vector<Yagi> designs = {
        {3, 0.4, 7.1, 0.482, 0.2, 0.2, {0.442}},
        {5, 0.8, 9.2, 0.482, 0.2, 0.2, {0.428, 0.424, 0.428}},
        {6, 1.2, 10.2, 0.482, 0.2, 0.25, {0.428, 0.420, 0.420, 0.428}},
        {12, 2.2, 12.25, 0.482, 0.2, 0.2, {0.432, 0.415, 0.407, 0.398, 0.390, 0.390, 0.390, 0.390, 0.398, 0.407}},
    };
    return designs;
}

// --- Location ------------------------------------------------------------------------------------
std::string toLocator(double lat, double lon, int pairs)
{
    if (!(std::fabs(lat) <= 90) || !std::isfinite(lon) || pairs < 1)
        return {};
    lon = std::fmod(lon + 180, 360);
    if (lon < 0)
        lon += 360;
    lat = std::min(lat + 90, 180 - 1e-9);
    std::string s;
    double lonStep = 20, latStep = 10;
    for (int p = 0; p < pairs; ++p) {
        // The tiny offset keeps a square's own corner inside it despite rounding.
        const int max = p == 0 ? 17 : p % 2 ? 9 : 23;
        const int a = std::min(max, int(lon / lonStep + 1e-9));
        const int b = std::min(max, int(lat / latStep + 1e-9));
        const char base = p % 2 ? '0' : p == 0 ? 'A' : 'a';
        s += char(base + a);
        s += char(base + b);
        lon = std::max(0.0, lon - a * lonStep);
        lat = std::max(0.0, lat - b * latStep);
        lonStep /= p % 2 ? 24 : 10;
        latStep /= p % 2 ? 24 : 10;
    }
    return s;
}

LatLon fromLocator(const std::string &text)
{
    const LatLon bad{nan(), nan(), false};
    if (text.size() < 2 || text.size() > 10 || text.size() % 2)
        return bad;
    double lon = -180, lat = -90, lonStep = 20, latStep = 10;
    for (std::size_t i = 0; i < text.size(); i += 2) {
        const int pair = int(i / 2);
        const int max = pair == 0 ? 18 : pair % 2 ? 10 : 24;
        const char base = pair % 2 ? '0' : 'A';
        const int a = std::toupper(static_cast<unsigned char>(text[i])) - base;
        const int b = std::toupper(static_cast<unsigned char>(text[i + 1])) - base;
        if (a < 0 || a >= max || b < 0 || b >= max)
            return bad;
        lon += a * lonStep;
        lat += b * latStep;
        if (i + 2 < text.size()) {
            lonStep /= pair % 2 ? 24 : 10;
            latStep /= pair % 2 ? 24 : 10;
        }
    }
    return {lat + latStep / 2, lon + lonStep / 2, true};
}

static double sphereDistanceKm(double la1, double lo1, double la2, double lo2)
{
    const double dla = rad(la2 - la1), dlo = rad(lo2 - lo1);
    const double h = std::pow(std::sin(dla / 2), 2)
        + std::cos(rad(la1)) * std::cos(rad(la2)) * std::pow(std::sin(dlo / 2), 2);
    return 2 * kEarthRadiusKm * std::asin(std::min(1.0, std::sqrt(h)));
}

static double sphereBearing(double la1, double lo1, double la2, double lo2)
{
    const double dlo = rad(lo2 - lo1);
    const double y = std::sin(dlo) * std::cos(rad(la2));
    const double x = std::cos(rad(la1)) * std::sin(rad(la2)) - std::sin(rad(la1)) * std::cos(rad(la2)) * std::cos(dlo);
    return std::fmod(deg(std::atan2(y, x)) + 360, 360);
}

// Geodesic on the WGS84 ellipsoid, Vincenty's inverse method (0.5 mm). It does not converge for points
// within about half a degree of being antipodal: the sphere is used there.
struct Geodesic { double km, bearing; };
static Geodesic geodesic(double la1, double lo1, double la2, double lo2)
{
    if (!std::isfinite(la1) || !std::isfinite(lo1) || !std::isfinite(la2) || !std::isfinite(lo2))
        return {nan(), nan()};
    const double a = 6378137.0, f = 1 / 298.257223563, b = a * (1 - f);
    const double L = rad(lo2 - lo1);
    const double U1 = std::atan((1 - f) * std::tan(rad(la1))), U2 = std::atan((1 - f) * std::tan(rad(la2)));
    const double sinU1 = std::sin(U1), cosU1 = std::cos(U1), sinU2 = std::sin(U2), cosU2 = std::cos(U2);
    double lambda = L, sinSigma = 0, cosSigma = 1, sigma = 0, cos2Alpha = 1, cos2SigmaM = 0, sinLambda = 0, cosLambda = 1;
    for (int i = 0; i < 200; ++i) {
        sinLambda = std::sin(lambda);
        cosLambda = std::cos(lambda);
        sinSigma = std::hypot(cosU2 * sinLambda, cosU1 * sinU2 - sinU1 * cosU2 * cosLambda);
        if (sinSigma == 0)
            return {0, 0};                         // same point
        cosSigma = sinU1 * sinU2 + cosU1 * cosU2 * cosLambda;
        sigma = std::atan2(sinSigma, cosSigma);
        const double sinAlpha = cosU1 * cosU2 * sinLambda / sinSigma;
        cos2Alpha = 1 - sinAlpha * sinAlpha;
        cos2SigmaM = cos2Alpha != 0 ? cosSigma - 2 * sinU1 * sinU2 / cos2Alpha : 0;   // equatorial line
        const double C = f / 16 * cos2Alpha * (4 + f * (4 - 3 * cos2Alpha));
        const double previous = lambda;
        lambda = L + (1 - C) * f * sinAlpha
            * (sigma + C * sinSigma * (cos2SigmaM + C * cosSigma * (-1 + 2 * cos2SigmaM * cos2SigmaM)));
        if (std::fabs(lambda - previous) < 1e-12) {
            const double u2 = cos2Alpha * (a * a - b * b) / (b * b);
            const double A = 1 + u2 / 16384 * (4096 + u2 * (-768 + u2 * (320 - 175 * u2)));
            const double B = u2 / 1024 * (256 + u2 * (-128 + u2 * (74 - 47 * u2)));
            const double dSigma = B * sinSigma * (cos2SigmaM + B / 4 * (cosSigma * (-1 + 2 * cos2SigmaM * cos2SigmaM)
                - B / 6 * cos2SigmaM * (-3 + 4 * sinSigma * sinSigma) * (-3 + 4 * cos2SigmaM * cos2SigmaM)));
            const double az = std::atan2(cosU2 * sinLambda, cosU1 * sinU2 - sinU1 * cosU2 * cosLambda);
            return {b * A * (sigma - dSigma) / 1000, std::fmod(deg(az) + 360, 360)};
        }
    }
    return {sphereDistanceKm(la1, lo1, la2, lo2), sphereBearing(la1, lo1, la2, lo2)};
}

double distanceKm(double la1, double lo1, double la2, double lo2) { return geodesic(la1, lo1, la2, lo2).km; }
double bearing(double la1, double lo1, double la2, double lo2) { return geodesic(la1, lo1, la2, lo2).bearing; }

// --- Link ----------------------------------------------------------------------------------------
double freeSpaceLoss(double km, double hz)
{
    return positive(km) && positive(hz) ? 20 * std::log10(4 * kPi * km * 1000 * hz / kC) : nan();
}
double fresnelRadius(double hz, double d1, double d2)
{
    return positive(hz) && positive(d1) && positive(d2) ? std::sqrt(kC / hz * d1 * d2 * 1000 / (d1 + d2)) : nan();
}
double radioHorizonKm(double h1, double h2)
{
    return h1 >= 0 && h2 >= 0 ? std::sqrt(2 * 4.0 / 3 * kEarthRadiusKm / 1000) * (std::sqrt(h1) + std::sqrt(h2)) : nan();
}
double earthBulge(double d1, double d2)
{
    return d1 >= 0 && d2 >= 0 ? d1 * d2 * 1000 / (2 * 4.0 / 3 * kEarthRadiusKm) : nan();
}

// --- Noise ---------------------------------------------------------------------------------------
double noiseFigureToKelvin(double nf) { return nf >= 0 ? 290 * (dbToPowerRatio(nf) - 1) : nan(); }
double kelvinToNoiseFigure(double k) { return k >= 0 ? 10 * std::log10(1 + k / 290) : nan(); }
double noiseFloorDbm(double nf, double bw)
{
    return positive(bw) && std::isfinite(nf) ? 10 * std::log10(1.380649e-23 * 290 * 1000 * bw) + nf : nan();
}

// --- Exposure ------------------------------------------------------------------------------------
double fieldLimit(double hz)
{
    const double f = hz / 1e6;
    if (!(f >= 0.003) || f > 300e3) return nan();
    if (f < 1) return 87;
    if (f < 10) return 87 / std::sqrt(f);
    if (f < 400) return 28;
    if (f < 2000) return 1.375 * std::sqrt(f);
    return 61;
}
double fieldStrength(double eirp, double d, double ground)
{
    return eirp >= 0 && positive(d) ? ground * std::sqrt(30 * eirp) / d : nan();
}
double safeDistance(double eirp, double hz, double ground)
{
    const double e = fieldLimit(hz);
    return eirp >= 0 && positive(e) ? ground * std::sqrt(30 * eirp) / e : nan();
}

// --- Components ----------------------------------------------------------------------------------
static std::string upper(const std::string &s)
{
    std::string r;
    for (char c : s)
        if (!std::isspace(static_cast<unsigned char>(c)))
            r += char(std::toupper(static_cast<unsigned char>(c)));
    return r;
}

// "4K7", "R22", "33": digits with one letter standing for the decimal point. letters maps to scale.
static double letterValue(const std::string &s, const std::vector<std::pair<char, double>> &letters, bool needLetter)
{
    std::string number;
    double scale = 1;
    int found = 0;
    for (char c : s) {
        if (std::isdigit(static_cast<unsigned char>(c))) {
            number += c;
            continue;
        }
        if (c == '.' || c == ',') {
            number += '.';
            continue;
        }
        const auto it = std::find_if(letters.begin(), letters.end(), [c](const auto &l) { return l.first == c; });
        if (it == letters.end() || ++found > 1)
            return nan();
        scale = it->second;
        number += '.';
    }
    if (needLetter && !found)
        return nan();
    double value = 0, weight = 1;
    bool fraction = false, digits = false;
    for (char c : number) {
        if (c == '.') {
            // "4.7K" holds a point and a letter: the second separator is at the end and adds nothing.
            fraction = true;
            continue;
        }
        digits = true;
        if (fraction)
            value += (c - '0') * (weight /= 10);
        else
            value = value * 10 + (c - '0');
    }
    return digits ? value * scale : nan();
}

double decodeResistor(const std::string &marking)
{
    static const int e96[96] = {
        100, 102, 105, 107, 110, 113, 115, 118, 121, 124, 127, 130, 133, 137, 140, 143, 147, 150, 154, 158, 162, 165, 169, 174,
        178, 182, 187, 191, 196, 200, 205, 210, 215, 221, 226, 232, 237, 243, 249, 255, 261, 267, 274, 280, 287, 294, 301, 309,
        316, 324, 332, 340, 348, 357, 365, 374, 383, 392, 402, 412, 422, 432, 442, 453, 464, 475, 487, 499, 511, 523, 536, 549,
        562, 576, 590, 604, 619, 634, 649, 665, 681, 698, 715, 732, 750, 768, 787, 806, 825, 845, 866, 887, 909, 931, 953, 976};
    const std::string s = upper(marking);
    if (s.empty())
        return nan();
    const bool allDigits = std::all_of(s.begin(), s.end(), [](unsigned char c) { return std::isdigit(c); });
    if (allDigits) {
        if (s.size() == 3 || s.size() == 4) {      // significant digits, then the number of zeros
            const int exponent = s.back() - '0';
            return std::stod(s.substr(0, s.size() - 1)) * std::pow(10, exponent);
        }
        return s.size() <= 2 ? std::stod(s) : nan();
    }
    if (s.size() == 3 && std::isdigit(static_cast<unsigned char>(s[0])) && std::isdigit(static_cast<unsigned char>(s[1]))) {
        static const std::vector<std::pair<char, double>> mult = {
            {'Z', .001}, {'Y', .01}, {'X', .1}, {'S', .1}, {'A', 1}, {'B', 10}, {'H', 10}, {'C', 100}, {'D', 1e3}, {'E', 1e4}, {'F', 1e5}};
        const int code = std::stoi(s.substr(0, 2));
        const auto it = std::find_if(mult.begin(), mult.end(), [&](const auto &m) { return m.first == s[2]; });
        if (it != mult.end())
            return code >= 1 && code <= 96 ? e96[code - 1] * it->second : nan();
    }
    return letterValue(s, {{'R', 1}, {'K', 1e3}, {'M', 1e6}, {'G', 1e9}}, true);
}

double decodeCapacitor(const std::string &marking)
{
    std::string s = upper(marking);
    for (std::size_t i; (i = s.find("\xC2\xB5")) != std::string::npos || (i = s.find("\xCE\xBC")) != std::string::npos;)
        s.replace(i, 2, "U");                      // both UTF-8 micro signs
    if (!s.empty() && s.back() == 'F')
        s.pop_back();
    if (s.empty())
        return nan();
    if (std::all_of(s.begin(), s.end(), [](unsigned char c) { return std::isdigit(c); })) {
        if (s.size() == 3) {                       // picofarads; 8 and 9 stand for x 0.01 and x 0.1
            const int e = s[2] - '0';
            return std::stod(s.substr(0, 2)) * std::pow(10, e == 9 ? -1 : e == 8 ? -2 : e) * 1e-12;
        }
        return s.size() < 3 ? std::stod(s) * 1e-12 : nan();
    }
    return letterValue(s, {{'P', 1e-12}, {'N', 1e-9}, {'U', 1e-6}, {'M', 1e-3}, {'R', 1e-12}}, true);
}

// --- Beacons -------------------------------------------------------------------------------------
const std::array<Beacon, 18> &beacons()
{
    static const std::array<Beacon, 18> list = {{
        {"4U1UN", "ONU, New York", 40.75, -73.97}, {"VE8AT", "Inuvik, Canada", 68.32, -133.53}, {"W6WX", "Mt Umunhum, États-Unis", 37.16, -121.90},
        {"KH6RS", "Maui, Hawaï", 20.77, -156.46}, {"ZL6B", "Masterton, Nouvelle-Zélande", -41.06, 175.60}, {"VK6RBP", "Rolystone, Australie", -32.11, 116.05},
        {"JA2IGY", "Mt Asama, Japon", 34.45, 136.79}, {"RR9O", "Novossibirsk, Russie", 54.98, 82.90}, {"VR2B", "Hong Kong", 22.27, 114.14},
        {"4S7B", "Colombo, Sri Lanka", 6.90, 79.87}, {"ZS6DN", "Pretoria, Afrique du Sud", -25.90, 28.27}, {"5Z4B", "Kariobangi, Kenya", -1.25, 36.88},
        {"4X6TU", "Tel-Aviv, Israël", 32.06, 34.80}, {"OH2B", "Lohja, Finlande", 60.32, 24.83}, {"CS3B", "Madère", 32.82, -17.23},
        {"LU4AA", "Buenos Aires, Argentine", -34.62, -58.42}, {"OA4B", "Lima, Pérou", -12.08, -76.97}, {"YV5B", "Caracas, Venezuela", 9.10, -67.85},
    }};
    return list;
}

int beaconOnAir(int band, long long utc)
{
    const long long slot = ((utc % 180) + 180) % 180 / 10;
    return int((slot - band + 18) % 18);
}

} // namespace radio
