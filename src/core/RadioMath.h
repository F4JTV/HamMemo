// SPDX-License-Identifier: GPL-3.0-or-later
// Radio and electronics formulas. Plain C++17, no Qt, SI units unless the name says otherwise.
// Every function returns NaN when its inputs make no physical sense.
#pragma once

#include <array>
#include <string>
#include <utility>
#include <vector>

namespace radio {

inline constexpr double kPi = 3.14159265358979323846;
inline constexpr double kC = 299792458.0;          // speed of light, m/s
inline constexpr double kDipoleGain = 2.15;        // half-wave dipole over isotropic, dB
inline constexpr double kEarthRadiusKm = 6371.0;
inline constexpr double kMu0 = 4e-7 * kPi;

double nan();
bool positive(double v);                           // finite and > 0

// --- Decibels and power levels -------------------------------------------------------------------
double dbToPowerRatio(double db);
double powerRatioToDb(double ratio);
double dbToVoltageRatio(double db);
double voltageRatioToDb(double ratio);
double dbiToDbd(double dbi);
double dbdToDbi(double dbd);
double wattsToDbm(double watts);
double dbmToWatts(double dbm);
double wattsToVolts(double watts, double ohms);    // RMS
double voltsToWatts(double volts, double ohms);
double voltsToDbuv(double volts);
double dbuvToVolts(double dbuv);

// --- S meter (IARU Region 1 R.1: 6 dB per unit, S9 = -73 dBm below 30 MHz, -93 dBm above) ---------
double sToDbm(double s, double dbOverS9, bool vhf);
struct SReading { double s; double over; };
SReading dbmToS(double dbm, bool vhf);

// --- Radiated power ------------------------------------------------------------------------------
struct Radiated { double antennaWatts, erpWatts, eirpWatts, netDb; };
Radiated radiated(double txWatts, double lossDb, double gainDbi);

// --- Waves ---------------------------------------------------------------------------------------
double wavelength(double hz);                      // also converts metres to hertz

// --- Electricity ---------------------------------------------------------------------------------
struct Ohm { double u, i, r, p; };
Ohm ohm(double u, double i, double r, double p);   // two values given, the other two as NaN
double seriesSum(const std::vector<double> &values);
double parallelSum(const std::vector<double> &values);
double inductorReactance(double hz, double henry);
double capacitorReactance(double hz, double farad);
double resonantFrequency(double henry, double farad);
double resonantInductance(double hz, double farad);
double resonantCapacitance(double hz, double henry);
struct Tuned { double f, q, bandwidth, parallelZ; };
Tuned tunedCircuit(double henry, double farad, double seriesOhms);
struct Impedance { double xl, xc, x, z, phaseDeg; };
Impedance rlcSeries(double hz, double ohms, double henry, double farad);
double rcCutoff(double ohms, double farad);
double rlCutoff(double ohms, double henry);
struct Pad { double side, middle; };               // pi: shunt, series. T: series, shunt.
Pad piPad(double attenuationDb, double z0);
Pad tPad(double attenuationDb, double z0);
double skinDepth(double hz, double resistivity, double relPermeability = 1.0);
struct WireR { double dc, ac, depth; };
double skinRatio(double radiusOverDepth);         // AC / DC resistance of a round wire
WireR wireResistance(double lengthM, double diameterM, double resistivity, double hz, double relPermeability = 1.0);

// --- Coils ---------------------------------------------------------------------------------------
double nagaokaCoefficient(double radius, double length);
double airCoilInductance(double turns, double radiusCm, double lengthCm);           // henry, current sheet
double airCoilTurns(double henry, double radiusCm, double lengthCm);
double toroidInductance(double turns, double alNanoHenry);
double toroidTurns(double henry, double alNanoHenry);

// --- Transmission lines --------------------------------------------------------------------------
double swrToRho(double swr);
double rhoToSwr(double rho);
double returnLossToRho(double db);
double rhoToReturnLoss(double rho);
double mismatchLoss(double rho);                   // dB
using LossPoint = std::pair<double, double>;       // MHz, dB per 100 m
double lossPer100m(const std::vector<LossPoint> &points, double mhz);
double lineLossWithSwr(double matchedDb, double swrAtLoad);
double quarterWaveZ(double z1, double z2);

// --- Yagi: NBS Technical Note 688, element diameter 0.0085 wavelength -----------------------------
struct Yagi { int elements; double boom, gainDbd, reflector, reflectorSpacing, directorSpacing; std::vector<double> directors; };
const std::vector<Yagi> &yagiDesigns();            // lengths and spacings in wavelengths

// --- Location and paths --------------------------------------------------------------------------
struct LatLon { double lat, lon; bool ok; };
std::string toLocator(double lat, double lon, int pairs = 3);
LatLon fromLocator(const std::string &locator);    // centre of the square
double distanceKm(double lat1, double lon1, double lat2, double lon2);   // geodesic on WGS84
double bearing(double lat1, double lon1, double lat2, double lon2);      // initial azimuth, degrees

// --- Link budget ---------------------------------------------------------------------------------
double freeSpaceLoss(double km, double hz);
double fresnelRadius(double hz, double d1Km, double d2Km);      // first zone, metres
double radioHorizonKm(double h1, double h2);       // 4/3 earth
double earthBulge(double d1Km, double d2Km);       // metres, 4/3 earth

// --- Receiver noise ------------------------------------------------------------------------------
double noiseFigureToKelvin(double nf);
double kelvinToNoiseFigure(double kelvin);
double noiseFloorDbm(double nf, double bandwidthHz);

// --- Exposure: general public limit of the French decree 2002-775 (EU 1999/519/EC), V/m -----------
double fieldLimit(double hz);
double fieldStrength(double eirpWatts, double metres, double groundFactor = 1.0);
double safeDistance(double eirpWatts, double hz, double groundFactor = 1.0);

// --- Components ----------------------------------------------------------------------------------
double decodeResistor(const std::string &marking); // 472, 4R7, 4K7, 01C (EIA-96), ohms
double decodeCapacitor(const std::string &marking);// 104, 4n7, p33, 33p, farads

// --- NCDXF / IBP beacons -------------------------------------------------------------------------
struct Beacon { const char *call, *place; double lat, lon; };
const std::array<Beacon, 18> &beacons();
int beaconOnAir(int band, long long utcSeconds);   // band 0 = 14.100 ... 4 = 28.200 MHz

} // namespace radio
