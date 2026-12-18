// SPDX-License-Identifier: GPL-3.0-or-later
// IGN grid gr3df97a, NTF to RGF93 (see NtfGrid.cpp).
#pragma once

#include <cstdint>

namespace geo::ntfgrid {

inline constexpr int kRows = 111;                  // 41.0 to 52.0 N
inline constexpr int kCols = 156;                  // 5.5 W to 10.0 E
inline constexpr double kSouth = 41.0;
inline constexpr double kWest = -5.5;
inline constexpr double kStep = 0.1;               // degrees
inline constexpr double kBase[3] = {-168.0, -60.0, 320.0};   // metres, added to the values below

// Row-major from the south-west node, in millimetres.
extern const std::int16_t kTx[kRows * kCols];
extern const std::int16_t kTy[kRows * kCols];
extern const std::int16_t kTz[kRows * kCols];

} // namespace geo::ntfgrid
