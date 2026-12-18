// SPDX-License-Identifier: GPL-3.0-or-later
// Coordinate systems: degrees (DD, DM, DMS), UTM and UPS, MGRS, Lambert 93, Lambert II étendu,
// DFCI grid, Maidenhead locator (in RadioMath) and GARS.
//
// Positions are WGS84 latitude and longitude in degrees. RGF93, the datum of Lambert 93, is taken
// as WGS84: the two differ by less than a metre in France. Lambert II étendu is on the NTF datum:
// the conversion uses the IGN grid gr3df97a, as the IGN does (about 1 cm, inside the grid only).
#pragma once

#include <string>

namespace geo {

struct Position {
    double lat, lon;
    bool ok;
    double cell = 0;        // half the size of the square the input names, metres (0: a point)
};

struct Plane {
    double x, y;
    bool ok;
};

// --- Degrees ---------------------------------------------------------------------------------------
// Reads "43.70312, 7.2625", "43,70312 7,2625", "43°42.187'N 7°15.75'E", "N 43 42 11.2 E 7 15 45",
// "7°15′45″ E 43°42′11″ N"... W or O for west. Without letters: latitude first.
Position parseDegrees(const std::string &text);
std::string formatDecimal(double lat, double lon);             // 43.703120, 7.262500
std::string formatMinutes(double lat, double lon);             // 43° 42,1872′ N 7° 15,7500′ E
std::string formatSeconds(double lat, double lon);             // 43° 42′ 11,23″ N 7° 15′ 45,00″ E
// One of them: seconds false gives 43° 42,1872′ N, true 43° 42′ 11,23″ N. O for west.
std::string formatAngle(double value, bool latitude, bool seconds);

// --- UTM and UPS (WGS84) ---------------------------------------------------------------------------
// From 80° S to 84° N: UTM, with the Norway and Svalbard zones. Elsewhere: UPS, zone 0, band A, B,
// Y or Z.
struct Utm {
    int zone;               // 1 to 60, 0 for UPS
    char band;              // latitude band, C to X, or A, B, Y, Z for UPS
    bool north;
    double easting, northing;
    bool ok;
};
Utm toUtm(double lat, double lon);
Position fromUtm(int zone, bool north, double easting, double northing);   // zone 0: UPS
Position parseUtm(const std::string &text);    // "32T 356123 4840456", "32N 356123E 4840456N", "Z 2123456 1987654"
std::string formatUtm(const Utm &utm);         // 32T 356123 4840456

// --- MGRS ------------------------------------------------------------------------------------------
std::string toMgrs(double lat, double lon, int digits = 5);    // 32T LP 56123 40456 (truncated, 1 m)
Position parseMgrs(const std::string &text);   // centre of the square

// --- Lambert ---------------------------------------------------------------------------------------
Plane toLambert93(double lat, double lon);     // France only, else not ok
Position fromLambert93(double x, double y);
Plane toLambert2e(double lat, double lon);     // through NTF: inside the IGN grid only
Position fromLambert2e(double x, double y);
Plane parsePlane(const std::string &text);     // "1044123 6298456", "X 1044123,5 Y 6298456", in km below 10000
std::string formatPlane(const Plane &p);       // X 1044123  Y 6298456

// NTF (Clarke 1880 IGN, Greenwich longitudes) and RGF93, with the IGN grid.
Position ntfToRgf93(double lat, double lon);
Position rgf93ToNtf(double lat, double lon);

// --- DFCI grid (on Lambert II étendu) --------------------------------------------------------------
std::string toDfci(double lat, double lon);    // KD42F7.5
Position parseDfci(const std::string &text);   // KD, KD42, KD42F7, KD42F7.5: centre of the square or zone

// --- GARS ------------------------------------------------------------------------------------------
std::string toGars(double lat, double lon);    // 361HN37
Position parseGars(const std::string &text);   // 361HN, 361HN3, 361HN37: centre of the cell

} // namespace geo
