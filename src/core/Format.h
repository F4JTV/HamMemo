// SPDX-License-Identifier: GPL-3.0-or-later
// Number parsing and French formatting shared by the C++ code and the interface.
#pragma once

#include <QString>

namespace format {

double parse(const QString &text);                 // accepts "14,2", "14.2", "1 250", "150e6"; NaN otherwise
QString number(double value, int significant = 4); // 12 345,6
QString fixed(double value, int decimals);
QString si(double value, const QString &unit, int significant = 4);   // 4,7 kΩ
QString frequency(double hz);                      // 14,074 MHz
QString range(double a, double b);                 // 14,000 à 14,350 MHz
QString fold(const QString &text);                 // lower case without accents, for searching

} // namespace format
