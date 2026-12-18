// SPDX-License-Identifier: GPL-3.0-or-later
// References:
// - Transverse Mercator: C. F. F. Karney, "Transverse Mercator with an accuracy of a few
//   nanometers", J. Geodesy 85 (2011), Krüger series to n^6.
// - UTM, UPS and MGRS: NGA.SIG.0012 (2014); letters as in GeographicLib.
// - Lambert, NTF and the grid: IGN notes NTG 71 (ALG0001 to ALG0004, ALG0009, ALG0012, ALG0019,
//   ALG0054) and NT/G 88 (gr3df97a).
// - DFCI: IGN note NTG 81; the five zones as in the IGN layer GEOGRAPHICALGRIDSYSTEM.DFCI.
// - GARS: NGA, Global Area Reference System.
//
// Numbers are read and written here without the C library: Qt sets the user's locale, where the
// decimal mark may be a comma.
#include "Coordinates.h"

#include "NtfGrid.h"

#include <algorithm>
#include <array>
#include <cctype>
#include <cmath>
#include <cstring>
#include <limits>
#include <vector>

namespace geo {

namespace {

constexpr double kPi = 3.14159265358979323846;
double rad(double d) { return d * kPi / 180; }
double deg(double r) { return r * 180 / kPi; }
double nan() { return std::numeric_limits<double>::quiet_NaN(); }
const Position kBad{nan(), nan(), false};

struct Ellipsoid {
    double a, f;
    double e2() const { return f * (2 - f); }
    double e() const { return std::sqrt(e2()); }
};
constexpr Ellipsoid kWgs84{6378137.0, 1 / 298.257223563};
constexpr Ellipsoid kGrs80{6378137.0, 1 / 298.257222101};
constexpr Ellipsoid kClarkeIgn{6378249.2, (6378249.2 - 6356515.0) / 6378249.2};
constexpr double kParis = 2.33722916666666667;     // 2° 20′ 14.025″ E of Greenwich

double wrapLongitude(double lon)
{
    lon = std::fmod(lon + 180, 360);
    if (lon < 0)
        lon += 360;
    return lon - 180;                                // -180 to 180 (180 itself becomes -180)
}

bool validLatLon(double lat, double lon) { return std::fabs(lat) <= 90 && std::isfinite(lon); }

// --- Text helpers --------------------------------------------------------------------------------

std::string upper(std::string s)
{
    for (char &c : s)
        c = char(std::toupper(static_cast<unsigned char>(c)));
    return s;
}

std::string withoutSpaces(const std::string &s)
{
    std::string out;
    for (char c : s)
        if (!std::isspace(static_cast<unsigned char>(c)))
            out += c;
    return out;
}

void replaceAll(std::string &s, const std::string &from, const std::string &to)
{
    for (std::size_t at = s.find(from); at != std::string::npos; at = s.find(from, at + to.size()))
        s.replace(at, from.size(), to);
}

bool isDigit(char c) { return c >= '0' && c <= '9'; }

// Digits with an optional fraction after '.', from text[at]. Exact to the last digit of a double.
bool readNumber(const std::string &text, std::size_t &at, double &value, bool &fraction)
{
    const std::size_t start = at;
    double mantissa = 0;
    int decimals = 0;
    fraction = false;
    while (at < text.size() && isDigit(text[at]))
        mantissa = mantissa * 10 + (text[at++] - '0');
    if (at < text.size() && text[at] == '.' && at + 1 < text.size() && isDigit(text[at + 1])) {
        fraction = true;
        ++at;
        while (at < text.size() && isDigit(text[at])) {
            mantissa = mantissa * 10 + (text[at++] - '0');
            ++decimals;
        }
    }
    if (at == start || decimals > 15)
        return false;
    value = mantissa / std::pow(10.0, decimals);
    return true;
}

// Every number of the text; letters, spaces and ";" separate them. False on any other character.
bool numbersOf(const std::string &text, std::vector<double> &numbers)
{
    numbers.clear();
    for (std::size_t at = 0; at < text.size();) {
        const char c = text[at];
        if (isDigit(c) || ((c == '-' || c == '+') && at + 1 < text.size() && isDigit(text[at + 1]))) {
            const bool negative = c == '-';
            if (!isDigit(c))
                ++at;
            double v;
            bool fraction;
            if (!readNumber(text, at, v, fraction))
                return false;
            numbers.push_back(negative ? -v : v);
        } else if (std::isspace(static_cast<unsigned char>(c)) || c == ',' || c == ';' || c == '=' || c == ':') {
            ++at;
        } else {
            return false;
        }
    }
    return true;
}

// The two readings of a comma: decimal mark when it sits between digits, or separator.
std::string commaAsPoint(std::string s)
{
    for (std::size_t i = 1; i + 1 < s.size(); ++i)
        if (s[i] == ',' && isDigit(s[i - 1]) && isDigit(s[i + 1]))
            s[i] = '.';
    return s;
}

std::string fixed(double v, int decimals, char point)
{
    const long long scale = static_cast<long long>(std::llround(std::pow(10.0, decimals)));
    const long long n = std::llround(std::fabs(v) * double(scale));
    std::string s = (v < 0 && n != 0 ? "-" : "") + std::to_string(n / scale);
    if (decimals > 0) {
        std::string tail = std::to_string(n % scale);
        s += point + std::string(std::size_t(decimals) - tail.size(), '0') + tail;
    }
    return s;
}

std::string twoDigits(long long v) { return (v < 10 ? "0" : "") + std::to_string(v); }

const char *const kDegree = "\xC2\xB0";
const char *const kPrime = "\xE2\x80\xB2";
const char *const kDoublePrime = "\xE2\x80\xB3";

// --- Transverse Mercator, Krüger series to n^6 ---------------------------------------------------

class TransverseMercator
{
public:
    explicit TransverseMercator(const Ellipsoid &el) : m_e(el.e())
    {
        const double n = el.f / (2 - el.f), n2 = n * n, n3 = n2 * n, n4 = n3 * n, n5 = n4 * n, n6 = n5 * n;
        m_a = el.a / (1 + n) * (1 + n2 / 4 + n4 / 64 + n6 / 256);
        m_alpha = {n / 2 - 2 * n2 / 3 + 5 * n3 / 16 + 41 * n4 / 180 - 127 * n5 / 288 + 7891 * n6 / 37800,
                   13 * n2 / 48 - 3 * n3 / 5 + 557 * n4 / 1440 + 281 * n5 / 630 - 1983433 * n6 / 1935360,
                   61 * n3 / 240 - 103 * n4 / 140 + 15061 * n5 / 26880 + 167603 * n6 / 181440,
                   49561 * n4 / 161280 - 179 * n5 / 168 + 6601661 * n6 / 7257600,
                   34729 * n5 / 80640 - 3418889 * n6 / 1995840,
                   212378941 * n6 / 319334400};
        m_beta = {n / 2 - 2 * n2 / 3 + 37 * n3 / 96 - n4 / 360 - 81 * n5 / 512 + 96199 * n6 / 604800,
                  n2 / 48 + n3 / 15 - 437 * n4 / 1440 + 46 * n5 / 105 - 1118711 * n6 / 3870720,
                  17 * n3 / 480 - 37 * n4 / 840 - 209 * n5 / 4480 + 5569 * n6 / 90720,
                  4397 * n4 / 161280 - 11 * n5 / 504 - 830251 * n6 / 7257600,
                  4583 * n5 / 161280 - 108847 * n6 / 3991680,
                  20648693 * n6 / 638668800};
    }

    // Metres with a scale of 1 on the central meridian; dlon from that meridian, degrees.
    void forward(double lat, double dlon, double &x, double &y) const
    {
        const double tau = std::tan(rad(lat)), lam = rad(dlon);
        const double tauc = conformal(tau);
        const double xi = std::atan2(tauc, std::cos(lam));
        const double eta = std::asinh(std::sin(lam) / std::hypot(tauc, std::cos(lam)));
        double xs = xi, es = eta;
        for (int j = 1; j <= 6; ++j) {
            xs += m_alpha[j - 1] * std::sin(2 * j * xi) * std::cosh(2 * j * eta);
            es += m_alpha[j - 1] * std::cos(2 * j * xi) * std::sinh(2 * j * eta);
        }
        x = m_a * es;
        y = m_a * xs;
    }

    void inverse(double x, double y, double &lat, double &dlon) const
    {
        const double xi = y / m_a, eta = x / m_a;
        double xs = xi, es = eta;
        for (int j = 1; j <= 6; ++j) {
            xs -= m_beta[j - 1] * std::sin(2 * j * xi) * std::cosh(2 * j * eta);
            es -= m_beta[j - 1] * std::cos(2 * j * xi) * std::sinh(2 * j * eta);
        }
        const double tauc = std::sin(xs) / std::hypot(std::sinh(es), std::cos(xs));
        lat = deg(std::atan(fromConformal(tauc)));
        dlon = deg(std::atan2(std::sinh(es), std::cos(xs)));
    }

    // tan of the conformal latitude from tan of the latitude, and back (Newton, Karney eq. 19-21).
    double conformal(double tau) const
    {
        const double sigma = std::sinh(m_e * std::atanh(m_e * tau / std::hypot(1.0, tau)));
        return tau * std::hypot(1.0, sigma) - sigma * std::hypot(1.0, tau);
    }
    double fromConformal(double tauc) const
    {
        const double e2m = 1 - m_e * m_e;
        double tau = tauc / e2m;
        for (int i = 0; i < 8; ++i) {
            const double tc = conformal(tau);
            const double step = (tauc - tc) / std::hypot(1.0, tc) * (1 + e2m * tau * tau) / (e2m * std::hypot(1.0, tau));
            tau += step;
            if (std::fabs(step) <= 1e-15 * std::max(1.0, std::fabs(tau)))
                break;
        }
        return tau;
    }

private:
    double m_e, m_a;
    std::array<double, 6> m_alpha, m_beta;
};

const TransverseMercator &utmProjection()
{
    static const TransverseMercator tm(kWgs84);
    return tm;
}

constexpr double kUtmScale = 0.9996;
constexpr double kUpsScale = 0.994;
const char *const kBands = "CDEFGHJKLMNPQRSTUVWX";

int utmZone(double lat, double lon)
{
    lon = wrapLongitude(lon);
    int zone = std::min(60, int(std::floor((lon + 180) / 6)) + 1);
    if (lat >= 56 && lat < 64 && lon >= 3 && lon < 12)
        zone = 32;
    if (lat >= 72 && lat < 84 && lon >= 0 && lon < 42)
        zone = lon < 9 ? 31 : lon < 21 ? 33 : lon < 33 ? 35 : 37;
    return zone;
}

int bandIndex(char band)
{
    const char *at = std::strchr(kBands, band);
    return band && at ? int(at - kBands) : -1;
}

double bandSouth(int index) { return -80 + 8 * index; }
double bandNorth(int index) { return index == 19 ? 84 : -72 + 8 * index; }

// --- Universal Polar Stereographic ---------------------------------------------------------------

double upsFactor()
{
    const double e = kWgs84.e();
    return 2 * kWgs84.a * kUpsScale / std::sqrt(std::pow(1 + e, 1 + e) * std::pow(1 - e, 1 - e));
}

void upsForward(bool north, double lat, double lon, double &x, double &y)
{
    const double e = kWgs84.e();
    const double s = std::sin(rad(north ? lat : -lat));
    const double t = std::sqrt((1 - s) / (1 + s) * std::pow((1 + e * s) / (1 - e * s), e));
    const double rho = upsFactor() * t;
    x = 2e6 + rho * std::sin(rad(lon));
    y = north ? 2e6 - rho * std::cos(rad(lon)) : 2e6 + rho * std::cos(rad(lon));
}

Position upsInverse(bool north, double x, double y)
{
    const double e = kWgs84.e();
    const double dx = x - 2e6, dy = y - 2e6;
    const double t = std::hypot(dx, dy) / upsFactor();
    double phi = kPi / 2 - 2 * std::atan(t);
    for (int i = 0; i < 30; ++i) {
        const double s = e * std::sin(phi);
        const double next = kPi / 2 - 2 * std::atan(t * std::pow((1 - s) / (1 + s), e / 2));
        const bool done = std::fabs(next - phi) < 1e-15;
        phi = next;
        if (done)
            break;
    }
    const double lon = dx == 0 && dy == 0 ? 0 : deg(north ? std::atan2(dx, -dy) : std::atan2(dx, dy));
    return {north ? deg(phi) : -deg(phi), lon, true};
}

// --- Lambert conic conformal ---------------------------------------------------------------------

double isometric(double phi, double e) { return std::atanh(std::sin(phi)) - e * std::atanh(e * std::sin(phi)); }

double fromIsometric(double l, double e)
{
    double phi = 2 * std::atan(std::exp(l)) - kPi / 2;
    for (int i = 0; i < 30; ++i) {
        const double s = e * std::sin(phi);
        const double next = 2 * std::atan(std::pow((1 + s) / (1 - s), e / 2) * std::exp(l)) - kPi / 2;
        const bool done = std::fabs(next - phi) < 1e-15;
        phi = next;
        if (done)
            break;
    }
    return phi;
}

class Lambert
{
public:
    // Two standard parallels (ALG0054).
    static Lambert secant(const Ellipsoid &el, double lat0, double lat1, double lat2, double lon0, double x0, double y0)
    {
        const double e = el.e(), p1 = rad(lat1), p2 = rad(lat2);
        const double n1 = el.a / std::sqrt(1 - el.e2() * std::pow(std::sin(p1), 2));
        const double n2 = el.a / std::sqrt(1 - el.e2() * std::pow(std::sin(p2), 2));
        Lambert l;
        l.m_e = e;
        l.m_n = std::log(n2 * std::cos(p2) / (n1 * std::cos(p1))) / (isometric(p1, e) - isometric(p2, e));
        l.m_c = n1 * std::cos(p1) / l.m_n * std::exp(l.m_n * isometric(p1, e));
        l.m_xs = x0;
        l.m_ys = y0 + l.m_c * std::exp(-l.m_n * isometric(rad(lat0), e));
        l.m_lon0 = lon0;
        return l;
    }
    // One tangent parallel with a scale factor (ALG0019).
    static Lambert tangent(const Ellipsoid &el, double lat0, double k0, double lon0, double x0, double y0)
    {
        const double e = el.e(), p0 = rad(lat0);
        const double n0 = el.a / std::sqrt(1 - el.e2() * std::pow(std::sin(p0), 2));
        Lambert l;
        l.m_e = e;
        l.m_n = std::sin(p0);
        l.m_c = k0 * n0 / std::tan(p0) * std::exp(l.m_n * isometric(p0, e));
        l.m_xs = x0;
        l.m_ys = y0 + k0 * n0 / std::tan(p0);
        l.m_lon0 = lon0;
        return l;
    }

    Plane forward(double lat, double lon) const
    {
        const double r = m_c * std::exp(-m_n * isometric(rad(lat), m_e));
        const double g = m_n * rad(lon - m_lon0);
        return {m_xs + r * std::sin(g), m_ys - r * std::cos(g), true};
    }
    Position inverse(double x, double y) const
    {
        const double dx = x - m_xs, dy = y - m_ys;
        const double r = std::hypot(dx, dy);
        if (!(r > 0))
            return kBad;
        const double g = std::atan2(dx, -dy);
        return {deg(fromIsometric(-std::log(r / m_c) / m_n, m_e)), m_lon0 + deg(g) / m_n, true};
    }

private:
    double m_e = 0, m_n = 0, m_c = 0, m_xs = 0, m_ys = 0, m_lon0 = 0;
};

const Lambert &lambert93()
{
    static const Lambert l = Lambert::secant(kGrs80, 46.5, 44, 49, 3, 700000, 6600000);
    return l;
}

const Lambert &lambert2e()      // NTF, longitudes from Paris
{
    static const Lambert l = Lambert::tangent(kClarkeIgn, 46.8, 0.99987742, 0, 600000, 2200000);
    return l;
}

// Area of use of Lambert 93 (EPSG:2154).
bool inFrance(double lat, double lon) { return lat >= 41.15 && lat <= 51.56 && lon >= -9.86 && lon <= 10.38; }

// --- Geocentric coordinates and the NTF grid -----------------------------------------------------

struct Cartesian { double x, y, z; };

Cartesian toCartesian(const Ellipsoid &el, double lat, double lon)
{
    const double p = rad(lat), l = rad(lon);
    const double n = el.a / std::sqrt(1 - el.e2() * std::pow(std::sin(p), 2));
    return {n * std::cos(p) * std::cos(l), n * std::cos(p) * std::sin(l), n * (1 - el.e2()) * std::sin(p)};
}

Position toGeographic(const Ellipsoid &el, const Cartesian &c)
{
    const double e2 = el.e2(), p = std::hypot(c.x, c.y);
    double phi = std::atan2(c.z, p * (1 - e2));
    for (int i = 0; i < 20; ++i) {
        const double n = el.a / std::sqrt(1 - e2 * std::pow(std::sin(phi), 2));
        const double h = p / std::cos(phi) - n;
        const double next = std::atan2(c.z, p * (1 - e2 * n / (n + h)));
        const bool done = std::fabs(next - phi) < 1e-15;
        phi = next;
        if (done)
            break;
    }
    return {deg(phi), deg(std::atan2(c.y, c.x)), true};
}

// Translation at an RGF93 position, bilinear between the grid nodes.
bool gridShift(double lat, double lon, Cartesian &t)
{
    using namespace ntfgrid;
    const double fi = (lat - kSouth) / kStep, fj = (lon - kWest) / kStep;
    if (!(fi >= 0 && fi <= kRows - 1 && fj >= 0 && fj <= kCols - 1))
        return false;
    const int i = std::min(int(fi), kRows - 2), j = std::min(int(fj), kCols - 2);
    const double u = fi - i, v = fj - j;
    auto at = [&](const std::int16_t *g, int k) {
        const int sw = i * kCols + j;
        return ((1 - u) * (1 - v) * g[sw] + (1 - u) * v * g[sw + 1] + u * (1 - v) * g[sw + kCols] + u * v * g[sw + kCols + 1])
            / 1000 + kBase[k];
    };
    t = {at(kTx, 0), at(kTy, 1), at(kTz, 2)};
    return true;
}

} // namespace

// --- NTF and RGF93 -------------------------------------------------------------------------------

Position ntfToRgf93(double lat, double lon)
{
    // The grid is given at RGF93 positions: start from the mean translation and repeat (NT/G 88).
    const Cartesian ntf = toCartesian(kClarkeIgn, lat, lon);
    Cartesian t{ntfgrid::kBase[0], ntfgrid::kBase[1], ntfgrid::kBase[2]};
    for (int i = 0; i < 5; ++i) {
        const Position p = toGeographic(kGrs80, {ntf.x + t.x, ntf.y + t.y, ntf.z + t.z});
        Cartesian next;
        if (!gridShift(p.lat, p.lon, next))
            return kBad;
        const bool done = std::fabs(next.x - t.x) + std::fabs(next.y - t.y) + std::fabs(next.z - t.z) < 1e-7;
        t = next;
        if (done)
            break;
    }
    return toGeographic(kGrs80, {ntf.x + t.x, ntf.y + t.y, ntf.z + t.z});
}

Position rgf93ToNtf(double lat, double lon)
{
    Cartesian t;
    if (!gridShift(lat, lon, t))
        return kBad;
    const Cartesian rgf = toCartesian(kGrs80, lat, lon);
    return toGeographic(kClarkeIgn, {rgf.x - t.x, rgf.y - t.y, rgf.z - t.z});
}

// --- Degrees -------------------------------------------------------------------------------------

namespace {

struct Token {
    enum Kind { Number, Hemisphere, Separator } kind;
    double value = 0;
    bool fraction = false;
    char mark = 0;          // d, m or s after a number
    bool negative = false;
    char hemisphere = 0;    // N, S, E, W
};

struct Group {
    std::vector<Token> numbers;
    char hemisphere = 0;
};

bool tokenize(const std::string &text, std::vector<Token> &tokens)
{
    for (std::size_t at = 0; at < text.size();) {
        const char c = text[at];
        if (std::isspace(static_cast<unsigned char>(c))) {
            ++at;
        } else if (c == ',' || c == ';' || c == '/') {
            tokens.push_back({Token::Separator});
            ++at;
        } else if (isDigit(c) || ((c == '-' || c == '+') && at + 1 < text.size() && isDigit(text[at + 1]))) {
            Token t{Token::Number};
            t.negative = c == '-';
            if (!isDigit(c))
                ++at;
            if (!readNumber(text, at, t.value, t.fraction))
                return false;
            while (at < text.size() && text[at] == ' ')
                ++at;
            if (at < text.size() && (text[at] == 'd' || text[at] == 'm' || text[at] == 's'))
                t.mark = text[at++];
            tokens.push_back(t);
        } else if (std::isalpha(static_cast<unsigned char>(c))) {
            std::string word;
            while (at < text.size() && std::isalpha(static_cast<unsigned char>(text[at])) && std::isupper(static_cast<unsigned char>(text[at])))
                word += text[at++];
            char h = 0;
            if (word == "N" || word == "NORD" || word == "NORTH")
                h = 'N';
            else if (word == "S" || word == "SUD" || word == "SOUTH")
                h = 'S';
            else if (word == "E" || word == "EST" || word == "EAST")
                h = 'E';
            else if (word == "W" || word == "O" || word == "OUEST" || word == "WEST")
                h = 'W';
            if (!h)
                return false;
            Token t{Token::Hemisphere};
            t.hemisphere = h;
            tokens.push_back(t);
        } else {
            return false;
        }
    }
    return true;
}

bool groupValue(const Group &g, double &value)
{
    double parts[3] = {0, 0, 0};
    bool used[3] = {false, false, false};
    int next = 0;
    for (std::size_t i = 0; i < g.numbers.size(); ++i) {
        const Token &t = g.numbers[i];
        const int slot = t.mark == 'd' ? 0 : t.mark == 'm' ? 1 : t.mark == 's' ? 2 : next;
        if (slot < next || slot > 2 || used[slot])
            return false;
        if ((i > 0 && t.negative) || (t.fraction && i + 1 < g.numbers.size()))
            return false;                            // a sign on the degrees only, decimals on the last part only
        parts[slot] = t.value;
        used[slot] = true;
        next = slot + 1;
    }
    if (!used[0] || parts[1] >= 60 || parts[2] >= 60 || (used[2] && !used[1]))
        return false;
    value = parts[0] + parts[1] / 60 + parts[2] / 3600;
    const bool negative = !g.numbers.empty() && g.numbers.front().negative;
    if (negative && (g.hemisphere == 'S' || g.hemisphere == 'W'))
        return false;
    if (negative || g.hemisphere == 'S' || g.hemisphere == 'W')
        value = -value;
    return true;
}

Position readDegrees(const std::string &text)
{
    std::vector<Token> tokens;
    if (!tokenize(text, tokens))
        return kBad;
    bool prefix = false;
    for (const Token &t : tokens)
        if (t.kind != Token::Separator) {
            prefix = t.kind == Token::Hemisphere;
            break;
        }
    std::vector<Group> groups;
    Group current;
    auto close = [&] {
        if (!current.numbers.empty() || current.hemisphere)
            groups.push_back(current);
        current = Group{};
    };
    for (const Token &t : tokens) {
        if (t.kind == Token::Separator) {
            if (!current.numbers.empty())
                close();
        } else if (t.kind == Token::Hemisphere) {
            if (prefix) {
                close();
                current.hemisphere = t.hemisphere;
            } else {
                if (current.numbers.empty() || current.hemisphere)
                    return kBad;
                current.hemisphere = t.hemisphere;
                close();
            }
        } else {
            if (t.mark == 'd' && !current.numbers.empty())
                close();
            current.numbers.push_back(t);
        }
    }
    close();
    // "43 42 7 15": the numbers split evenly.
    if (groups.size() == 1 && !groups[0].hemisphere) {
        const std::vector<Token> all = groups[0].numbers;
        bool marked = false;
        for (const Token &t : all)
            marked = marked || t.mark;
        if (marked || all.size() % 2 || all.empty())
            return kBad;
        groups.assign(2, Group{});
        groups[0].numbers.assign(all.begin(), all.begin() + long(all.size() / 2));
        groups[1].numbers.assign(all.begin() + long(all.size() / 2), all.end());
    }
    if (groups.size() != 2 || groups[0].numbers.size() > 3 || groups[1].numbers.size() > 3)
        return kBad;
    double a, b;
    if (!groupValue(groups[0], a) || !groupValue(groups[1], b))
        return kBad;
    auto axis = [](char h) { return h == 'N' || h == 'S' ? 1 : h == 'E' || h == 'W' ? 2 : 0; };
    int ax = axis(groups[0].hemisphere), bx = axis(groups[1].hemisphere);
    if (!ax && !bx) {
        ax = 1;
        bx = 2;
    } else if (!ax) {
        ax = 3 - bx;
    } else if (!bx) {
        bx = 3 - ax;
    }
    if (ax == bx)
        return kBad;
    const double lat = ax == 1 ? a : b, lon = ax == 1 ? b : a;
    if (std::fabs(lat) > 90 || std::fabs(lon) > 180)
        return kBad;
    return {lat, lon, true};
}

} // namespace

Position parseDegrees(const std::string &input)
{
    // Letters in capitals; the marks become d, m and s.
    std::string s = upper(input);
    static const std::pair<const char *, const char *> marks[] = {
        {"\xC2\xB0", "d"}, {"\xC2\xBA", "d"}, {"\xE2\x80\xB3", "s"}, {"\xE2\x80\x9D", "s"}, {"\xE2\x80\x9C", "s"},
        {"''", "s"}, {"\"", "s"}, {"\xE2\x80\xB2", "m"}, {"\xE2\x80\x99", "m"}, {"\xE2\x80\x98", "m"},
        {"\xC2\xB4", "m"}, {"'", "m"}, {"`", "m"}, {"\xC2\xA0", " "}, {"\xE2\x80\xAF", " "}, {"\xE2\x88\x92", "-"}};
    for (const auto &[from, to] : marks)
        replaceAll(s, from, to);
    // A French decimal comma first ("43,5 7,2" is 43.5 and 7.2), then the comma as a separator.
    if (s.find('.') == std::string::npos) {
        const Position p = readDegrees(commaAsPoint(s));
        if (p.ok)
            return p;
    }
    return readDegrees(s);
}

std::string formatDecimal(double lat, double lon)
{
    if (!validLatLon(lat, lon))
        return {};
    return fixed(lat, 6, '.') + ", " + fixed(wrapLongitude(lon) == -180 && lon > 0 ? 180 : wrapLongitude(lon), 6, '.');
}

std::string formatAngle(double v, bool latitude, bool seconds)
{
    if (!std::isfinite(v))
        return {};
    const char side = latitude ? (v < 0 ? 'S' : 'N') : (v < 0 ? 'O' : 'E');
    if (seconds) {
        const long long total = std::llround(std::fabs(v) * 360000);      // 1/100 of a second
        const long long hundredths = total % 6000;
        return std::to_string(total / 360000) + kDegree + " " + twoDigits(total / 6000 % 60) + kPrime + " "
            + twoDigits(hundredths / 100) + "," + twoDigits(hundredths % 100) + kDoublePrime + " " + side;
    }
    const long long total = std::llround(std::fabs(v) * 600000);          // 1/10000 of a minute
    const long long m = total % 600000;
    std::string fraction = std::to_string(m % 10000);
    fraction.insert(0, 4 - fraction.size(), '0');
    return std::to_string(total / 600000) + kDegree + " " + twoDigits(m / 10000) + "," + fraction + kPrime + " " + side;
}

std::string formatMinutes(double lat, double lon)
{
    return validLatLon(lat, lon) ? formatAngle(lat, true, false) + " " + formatAngle(wrapLongitude(lon), false, false) : std::string();
}

std::string formatSeconds(double lat, double lon)
{
    return validLatLon(lat, lon) ? formatAngle(lat, true, true) + " " + formatAngle(wrapLongitude(lon), false, true) : std::string();
}

// --- UTM and UPS ---------------------------------------------------------------------------------

Utm toUtm(double lat, double lon)
{
    if (!validLatLon(lat, lon))
        return {0, 0, true, nan(), nan(), false};
    lon = wrapLongitude(lon);
    if (lat < -80 || lat >= 84) {
        const bool north = lat > 0;
        double x, y;
        upsForward(north, lat, lon, x, y);
        return {0, north ? (x < 2e6 ? 'Y' : 'Z') : (x < 2e6 ? 'A' : 'B'), north, x, y, true};
    }
    const int zone = utmZone(lat, lon);
    double x, y;
    utmProjection().forward(lat, lon - (zone * 6 - 183), x, y);
    const char band = kBands[std::min(19, int(std::floor((lat + 80) / 8)))];
    return {zone, band, lat >= 0, 500000 + kUtmScale * x, kUtmScale * y + (lat < 0 ? 1e7 : 0), true};
}

Position fromUtm(int zone, bool north, double easting, double northing)
{
    if (!std::isfinite(easting) || !std::isfinite(northing))
        return kBad;
    if (zone == 0)
        return upsInverse(north, easting, northing);
    if (zone < 1 || zone > 60)
        return kBad;
    double lat, dlon;
    utmProjection().inverse((easting - 500000) / kUtmScale, (northing - (north ? 0 : 1e7)) / kUtmScale, lat, dlon);
    return {lat, wrapLongitude(dlon + zone * 6 - 183), true};
}

namespace {

// Band and position agree, with half a degree to spare.
bool inBand(const Position &p, int band) { return p.ok && p.lat >= bandSouth(band) - 0.5 && p.lat <= bandNorth(band) + 0.5; }

// Two numbers, with optional E/N/m marks: the easting and the northing.
bool eastingNorthing(std::string text, double &e, double &n)
{
    for (const char *mark : {"ME", "MN", "E", "N", "M", "X", "Y"})
        replaceAll(text, mark, " ");
    std::vector<double> v;
    if (numbersOf(text, v) && v.size() == 2) {
        e = v[0];
        n = v[1];
        return e >= 0 && n >= 0;
    }
    if (numbersOf(commaAsPoint(text), v) && v.size() == 2) {
        e = v[0];
        n = v[1];
        return e >= 0 && n >= 0;
    }
    return false;
}

} // namespace

Position parseUtm(const std::string &input)
{
    std::string s = upper(input);
    replaceAll(s, "UTM", " ");
    replaceAll(s, "UPS", " ");
    std::size_t at = 0;
    while (at < s.size() && s[at] == ' ')
        ++at;
    double e, n;
    // UPS: a letter, then the easting and the northing.
    if (at < s.size() && std::strchr("ABYZ", s[at]) && (at + 1 == s.size() || !std::isalpha(static_cast<unsigned char>(s[at + 1])))) {
        const char band = s[at];
        if (!eastingNorthing(s.substr(at + 1), e, n))
            return kBad;
        const bool north = band == 'Y' || band == 'Z';
        const Position p = fromUtm(0, north, e, n);
        if (!p.ok || (north ? p.lat < 83.5 : p.lat > -79.5) || (band == 'A' || band == 'Y') != (e < 2e6))
            return kBad;
        return p;
    }
    int zone = 0;
    std::size_t digits = 0;
    while (at < s.size() && isDigit(s[at]) && digits < 2) {
        zone = zone * 10 + (s[at++] - '0');
        ++digits;
    }
    if (!digits || zone < 1 || zone > 60)
        return kBad;
    while (at < s.size() && s[at] == ' ')
        ++at;
    if (at >= s.size() || !std::isalpha(static_cast<unsigned char>(s[at])))
        return kBad;                                 // the band or the hemisphere is needed
    const char letter = s[at++];
    if (at < s.size() && std::isalpha(static_cast<unsigned char>(s[at])))
        return kBad;
    if (!eastingNorthing(s.substr(at), e, n) || e >= 1e6 || n > 1e7)
        return kBad;
    const int band = bandIndex(letter);
    if (band >= 0) {
        const Position p = fromUtm(zone, letter >= 'N', e, n);
        if (inBand(p, band))
            return p;
    }
    // "32N" and "32S" may also name the hemisphere.
    if (letter == 'N' || letter == 'S') {
        const Position p = fromUtm(zone, letter == 'N', e, n);
        if (p.ok && (letter == 'N' ? p.lat >= 0 && p.lat < 84.5 : p.lat < 0 && p.lat > -80.5))
            return p;
    }
    return kBad;
}

std::string formatUtm(const Utm &u)
{
    if (!u.ok)
        return {};
    const std::string en = fixed(u.easting, 0, ',') + " " + fixed(u.northing, 0, ',');
    return u.zone == 0 ? std::string(1, u.band) + " " + en : std::to_string(u.zone) + u.band + " " + en;
}

// --- MGRS ----------------------------------------------------------------------------------------

namespace {

const char *const kUtmColumns[3] = {"ABCDEFGH", "JKLMNPQR", "STUVWXYZ"};
const char *const kUtmRows = "ABCDEFGHJKLMNPQRSTUV";
// UPS: bands A, B (south), Y, Z (north); first column and row, in 100 km.
const char *const kUpsColumns[4] = {"JKLPQRSTUXYZ", "ABCFGHJKLPQR", "RSTUXYZ", "ABCFGHJ"};
const char *const kUpsRows[2] = {"ABCDEFGHJKLMNPQRSTUVWXYZ", "ABCDEFGHJKLMNP"};
const int kUpsFirstColumn[4] = {8, 20, 13, 20};
const int kUpsFirstRow[2] = {8, 13};

int indexIn(const char *set, char c)
{
    const char *at = std::strchr(set, c);
    return c && at ? int(at - set) : -1;
}

} // namespace

std::string toMgrs(double lat, double lon, int digits)
{
    const Utm u = toUtm(lat, lon);
    if (!u.ok || digits < 0 || digits > 5)
        return {};
    // MGRS truncates: the reference names the square that holds the point.
    const long long e = static_cast<long long>(std::floor(u.easting)), n = static_cast<long long>(std::floor(u.northing));
    const int ix = int(e / 100000), iy = int(n / 100000);
    std::string square;
    if (u.zone == 0) {
        const int b = indexIn("ABYZ", u.band), hemisphere = b / 2;
        const int c = ix - kUpsFirstColumn[b], r = iy - kUpsFirstRow[hemisphere];
        if (c < 0 || c >= int(std::strlen(kUpsColumns[b])) || r < 0 || r >= int(std::strlen(kUpsRows[hemisphere])))
            return {};
        square = std::string(1, u.band) + " " + kUpsColumns[b][c] + kUpsRows[hemisphere][r];
    } else {
        if (ix < 1 || ix > 8)
            return {};
        const int row = (iy % 20 + (u.zone % 2 ? 0 : 5)) % 20;
        square = std::to_string(u.zone) + u.band + " " + kUtmColumns[(u.zone - 1) % 3][ix - 1] + kUtmRows[row];
    }
    if (digits == 0)
        return square;
    const long long unit = static_cast<long long>(std::llround(std::pow(10.0, 5 - digits)));
    auto part = [&](long long v) {
        std::string s = std::to_string(v % 100000 / unit);
        return std::string(std::size_t(digits) - s.size(), '0') + s;
    };
    return square + " " + part(e) + " " + part(n);
}

Position parseMgrs(const std::string &input)
{
    const std::string s = upper(withoutSpaces(input));
    std::size_t at = 0;
    int zone = 0;
    while (at < s.size() && at < 2 && isDigit(s[at]))
        zone = zone * 10 + (s[at++] - '0');
    if (s.size() < at + 3)
        return kBad;
    const char band = s[at], column = s[at + 1], row = s[at + 2];
    const std::string digits = s.substr(at + 3);
    if (digits.size() % 2 || digits.size() > 10 || !std::all_of(digits.begin(), digits.end(), isDigit))
        return kBad;
    const int k = int(digits.size() / 2);
    const double unit = std::pow(10.0, 5 - k);
    double offE = 0, offN = 0;
    for (int i = 0; i < k; ++i) {
        offE = offE * 10 + (digits[std::size_t(i)] - '0');
        offN = offN * 10 + (digits[std::size_t(k + i)] - '0');
    }
    offE = offE * unit + unit / 2;
    offN = offN * unit + unit / 2;
    Position p = kBad;
    if (at == 0) {
        const int b = indexIn("ABYZ", band);
        if (b < 0)
            return kBad;
        const int hemisphere = b / 2;
        const int c = indexIn(kUpsColumns[b], column), r = indexIn(kUpsRows[hemisphere], row);
        if (c < 0 || r < 0)
            return kBad;
        p = upsInverse(hemisphere == 1, (c + kUpsFirstColumn[b]) * 1e5 + offE, (r + kUpsFirstRow[hemisphere]) * 1e5 + offN);
        if (hemisphere == 1 ? p.lat < 83.5 : p.lat > -79.5)
            return kBad;
    } else {
        const int b = bandIndex(band);
        const int c = zone >= 1 && zone <= 60 ? indexIn(kUtmColumns[(zone - 1) % 3], column) : -1;
        const int r = indexIn(kUtmRows, row);
        if (b < 0 || c < 0 || r < 0)
            return kBad;
        const double easting = (c + 1) * 1e5 + offE;
        // The row letters repeat every 2000 km: the latitude band picks the right cycle.
        const double base = ((r - (zone % 2 ? 0 : 5) + 20) % 20) * 1e5 + offN;
        const double middle = (bandSouth(b) + bandNorth(b)) / 2;
        double x, y;
        utmProjection().forward(middle, 0, x, y);
        const double expected = kUtmScale * y + (middle < 0 ? 1e7 : 0);
        const double northing = base + std::round((expected - base) / 2e6) * 2e6;
        p = fromUtm(zone, band >= 'N', easting, northing);
        if (!inBand(p, b))
            return kBad;
    }
    p.cell = unit / 2;
    return p;
}

// --- Lambert -------------------------------------------------------------------------------------

Plane toLambert93(double lat, double lon)
{
    if (!validLatLon(lat, lon) || !inFrance(lat, lon))
        return {nan(), nan(), false};
    return lambert93().forward(lat, lon);
}

Position fromLambert93(double x, double y)
{
    const Position p = lambert93().inverse(x, y);
    return p.ok && inFrance(p.lat, p.lon) ? p : kBad;
}

Plane toLambert2e(double lat, double lon)
{
    if (!validLatLon(lat, lon))
        return {nan(), nan(), false};
    const Position ntf = rgf93ToNtf(lat, lon);
    return ntf.ok ? lambert2e().forward(ntf.lat, ntf.lon - kParis) : Plane{nan(), nan(), false};
}

Position fromLambert2e(double x, double y)
{
    const Position ntf = lambert2e().inverse(x, y);
    return ntf.ok ? ntfToRgf93(ntf.lat, ntf.lon + kParis) : kBad;
}

Plane parsePlane(const std::string &input)
{
    const std::string s = upper(input);
    double x, y;
    if (!eastingNorthing(s, x, y))
        return {nan(), nan(), false};
    if (x < 10000 && y < 10000) {                     // kilometres
        x *= 1000;
        y *= 1000;
    }
    return {x, y, true};
}

std::string formatPlane(const Plane &p)
{
    return p.ok ? "X " + fixed(p.x, 0, ',') + "  Y " + fixed(p.y, 0, ',') : std::string();
}

// --- DFCI ----------------------------------------------------------------------------------------

namespace {
const char *const kDfci100 = "ABCDEFGHKLMN";      // A: 0 km east, 1500 km north
const char *const kDfci2 = "ABCDEFGHKL";
}

std::string toDfci(double lat, double lon)
{
    const Plane p = toLambert2e(lat, lon);
    if (!p.ok)
        return {};
    const double x = p.x, y = p.y - 1.5e6;
    if (x < 0 || y < 0 || x >= 1.2e6 || y >= 1.2e6)
        return {};
    // In metres, from the south-west corner of the square of each level.
    const long long mx = static_cast<long long>(std::floor(x)), my = static_cast<long long>(std::floor(y));
    std::string code;
    code += kDfci100[mx / 100000];
    code += kDfci100[my / 100000];
    code += char('0' + 2 * (mx % 100000 / 20000));
    code += char('0' + 2 * (my % 100000 / 20000));
    code += kDfci2[mx % 20000 / 2000];
    code += char('0' + my % 20000 / 2000);
    const long long rx = mx % 2000, ry = my % 2000;
    const int zone = rx >= 500 && rx < 1500 && ry >= 500 && ry < 1500 ? 5 : ry >= 1000 ? (rx < 1000 ? 1 : 2) : (rx >= 1000 ? 3 : 4);
    return code + "." + char('0' + zone);
}

Position parseDfci(const std::string &input)
{
    std::string s = upper(withoutSpaces(input));
    replaceAll(s, ".", "");
    if (s.size() != 2 && s.size() != 4 && s.size() != 6 && s.size() != 7)
        return kBad;
    const int ex = indexIn(kDfci100, s[0]), ny = indexIn(kDfci100, s[1]);
    if (ex < 0 || ny < 0)
        return kBad;
    double x = ex * 1e5, y = ny * 1e5, half = 5e4;
    if (s.size() >= 4) {
        const int a = s[2] - '0', b = s[3] - '0';
        if (!isDigit(s[2]) || !isDigit(s[3]) || a % 2 || b % 2)
            return kBad;
        x += a * 1e4;
        y += b * 1e4;
        half = 1e4;
    }
    if (s.size() >= 6) {
        const int a = indexIn(kDfci2, s[4]);
        if (a < 0 || !isDigit(s[5]))
            return kBad;
        x += a * 2000;
        y += (s[5] - '0') * 2000;
        half = 1000;
    }
    double cx = half, cy = half;
    if (s.size() == 7) {
        // Zones 1 to 4 are the corner squares less the central one: their centres of gravity.
        const double low = 1250.0 / 3, high = 2000 - low;
        switch (s[6]) {
        case '1': cx = low; cy = high; break;
        case '2': cx = high; cy = high; break;
        case '3': cx = high; cy = low; break;
        case '4': cx = low; cy = low; break;
        case '5': cx = 1000; cy = 1000; break;
        default: return kBad;
        }
        half = 500;
    }
    Position p = fromLambert2e(x + cx, 1.5e6 + y + cy);
    p.cell = half;
    return p;
}

// --- GARS ----------------------------------------------------------------------------------------

namespace {
const char *const kGarsLetters = "ABCDEFGHJKLMNPQRSTUVWXYZ";
}

std::string toGars(double lat, double lon)
{
    if (!validLatLon(lat, lon))
        return {};
    lon = std::clamp(wrapLongitude(lon) == -180 && lon > 0 ? 180.0 : wrapLongitude(lon), -180.0, 180.0);
    // In cells of 5 minutes from 180° W and 90° S.
    const int x = std::clamp(int(std::floor((lon + 180) * 12)), 0, 4319);
    const int y = std::clamp(int(std::floor((lat + 90) * 12)), 0, 2159);
    const int band = x / 6 + 1, latBand = y / 6;
    const int qx = x % 6 / 3, qy = y % 6 / 3, kx = x % 3, ky = y % 3;
    std::string s = std::to_string(band);
    s.insert(0, 3 - s.size(), '0');
    s += kGarsLetters[latBand / 24];
    s += kGarsLetters[latBand % 24];
    s += char('1' + (qy ? 0 : 2) + qx);
    s += char('1' + (2 - ky) * 3 + kx);
    return s;
}

Position parseGars(const std::string &input)
{
    const std::string s = upper(withoutSpaces(input));
    if (s.size() < 5 || s.size() > 7 || !isDigit(s[0]) || !isDigit(s[1]) || !isDigit(s[2]))
        return kBad;
    const int band = (s[0] - '0') * 100 + (s[1] - '0') * 10 + (s[2] - '0');
    const int l1 = indexIn(kGarsLetters, s[3]), l2 = indexIn(kGarsLetters, s[4]);
    if (band < 1 || band > 720 || l1 < 0 || l2 < 0 || l1 * 24 + l2 >= 360)
        return kBad;
    double west = (band - 1) * 0.5 - 180, south = (l1 * 24 + l2) * 0.5 - 90, size = 0.5;
    if (s.size() >= 6) {
        const int q = s[5] - '1';
        if (q < 0 || q > 3)
            return kBad;
        size = 0.25;
        west += (q % 2) * size;
        south += (q < 2 ? 1 : 0) * size;
    }
    if (s.size() == 7) {
        const int k = s[6] - '1';
        if (k < 0 || k > 8)
            return kBad;
        size /= 3;
        west += (k % 3) * size;
        south += (2 - k / 3) * size;
    }
    Position p{south + size / 2, west + size / 2, true};
    p.cell = size / 2 * 111320;                      // metres along the meridian
    return p;
}

} // namespace geo
