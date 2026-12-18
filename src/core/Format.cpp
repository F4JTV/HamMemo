// SPDX-License-Identifier: GPL-3.0-or-later
#include "Format.h"

#include <QStringList>

#include <cmath>
#include <limits>

namespace format {

static const QChar kNbsp(0x00A0);
static const QString kNone = QStringLiteral("—");

double parse(const QString &text)
{
    QString s;
    for (QChar c : text) {
        if (c.isSpace())
            continue;
        if (c == QLatin1Char(','))
            c = QLatin1Char('.');
        else if (c == QChar(0x2212))               // typographic minus
            c = QLatin1Char('-');
        s += c;
    }
    bool ok = false;
    const double v = s.toDouble(&ok);              // C locale
    return ok && std::isfinite(v) ? v : std::numeric_limits<double>::quiet_NaN();
}

static QString localized(QString s)
{
    int dot = int(s.indexOf(QLatin1Char('.')));
    const int start = s.startsWith(QLatin1Char('-')) ? 1 : 0;
    int end = dot < 0 ? int(s.size()) : dot;
    if (end - start > 4) {
        for (int i = end - 3; i > start; i -= 3)
            s.insert(i, kNbsp);
    }
    s.replace(QLatin1Char('.'), QLatin1Char(','));
    if (start)
        s[0] = QChar(0x2212);
    return s;
}

QString fixed(double v, int decimals)
{
    if (!std::isfinite(v))
        return kNone;
    QString s = QString::number(v, 'f', decimals);
    if (s.startsWith(QLatin1Char('-')) && s.toDouble() == 0)
        s.remove(0, 1);
    return localized(s);
}

QString number(double v, int sig)
{
    if (!std::isfinite(v))
        return kNone;
    if (v == 0)
        return QStringLiteral("0");
    const double a = std::fabs(v);
    if (a >= 1e9 || a < 1e-4) {
        QString s = QString::number(v, 'e', sig - 1);
        QString mantissa = s.section(QLatin1Char('e'), 0, 0);
        const int exponent = s.section(QLatin1Char('e'), 1).toInt();
        if (mantissa.contains(QLatin1Char('.'))) {
            while (mantissa.endsWith(QLatin1Char('0')))
                mantissa.chop(1);
            if (mantissa.endsWith(QLatin1Char('.')))
                mantissa.chop(1);
        }
        return localized(mantissa) + QStringLiteral("e%1").arg(exponent);
    }
    const int digits = int(std::floor(std::log10(a))) + 1;
    const int decimals = std::max(0, sig - digits);
    QString s = QString::number(v, 'f', decimals);
    if (s.contains(QLatin1Char('.'))) {
        while (s.endsWith(QLatin1Char('0')))
            s.chop(1);
        if (s.endsWith(QLatin1Char('.')))
            s.chop(1);
    }
    return localized(s);
}

QString si(double v, const QString &unit, int sig)
{
    if (!std::isfinite(v))
        return kNone;
    if (v == 0)
        return QLatin1Char('0') + (QString(kNbsp) + unit);
    static const QStringList prefixes = {QStringLiteral("f"), QStringLiteral("p"), QStringLiteral("n"), QStringLiteral("µ"), QStringLiteral("m"),
                                         QString(), QStringLiteral("k"), QStringLiteral("M"), QStringLiteral("G"), QStringLiteral("T")};
    int e = int(std::floor(std::log10(std::fabs(v)) / 3 + 1e-12));
    // 999.96 at 4 digits would read 1000: move to the next prefix.
    const double scaled = std::fabs(v) / std::pow(1000, e);
    if (std::round(scaled * std::pow(10, sig - 3)) >= std::pow(10, sig))
        ++e;
    e = std::min(4, std::max(-5, e));
    return number(v / std::pow(1000, e), sig) + kNbsp + prefixes[e + 5] + unit;
}

// Decimals needed to write the frequency exactly, between min and max.
static int decimalsFor(double v, int min, int max)
{
    for (int d = min; d < max; ++d) {
        const double p = std::pow(10, d);
        if (std::fabs(std::round(v * p) / p - v) < 5e-8)
            return d;
    }
    return max;
}

struct Scale { double factor; QString unit; int decimals; };
static Scale scaleFor(double hz)
{
    if (hz < 1e6) return {1e3, QStringLiteral("kHz"), 0};
    if (hz < 1e9) return {1e6, QStringLiteral("MHz"), 3};
    if (hz < 1e10) return {1e6, QStringLiteral("MHz"), 0};
    return {1e9, QStringLiteral("GHz"), 0};
}

QString frequency(double hz)
{
    if (!std::isfinite(hz) || hz <= 0)
        return kNone;
    const Scale s = scaleFor(hz);
    const double v = hz / s.factor;
    return localized(QString::number(v, 'f', decimalsFor(v, s.decimals, 6))) + kNbsp + s.unit;
}

QString range(double a, double b)
{
    const Scale s = scaleFor(a);
    const int d = std::max(decimalsFor(a / s.factor, s.decimals, 6), decimalsFor(b / s.factor, s.decimals, 6));
    return localized(QString::number(a / s.factor, 'f', d)) + QStringLiteral(" à ")
        + localized(QString::number(b / s.factor, 'f', d)) + kNbsp + s.unit;
}

QString fold(const QString &text)
{
    QString out;
    const QString d = text.normalized(QString::NormalizationForm_KD).toLower();
    for (QChar c : d) {
        if (c.category() == QChar::Mark_NonSpacing)
            continue;
        out += c == QChar(0x2019) ? QLatin1Char('\'') : c;
    }
    return out;
}

} // namespace format
