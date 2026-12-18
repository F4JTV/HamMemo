// SPDX-License-Identifier: GPL-3.0-or-later
#include "CallsignLookup.h"

#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>

bool CallsignLookup::load(const QString &csvPath, const QString &namesPath)
{
    QFile names(namesPath), csv(csvPath);
    if (!names.open(QIODevice::ReadOnly) || !csv.open(QIODevice::ReadOnly))
        return false;
    const QJsonObject french = QJsonDocument::fromJson(names.readAll()).object();
    m_entities.clear();
    m_prefixes.clear();
    m_calls.clear();

    // Alias: optional "=" for a whole call, then overrides (cq)[itu]<lat/lon>{continent}~offset~
    static const QRegularExpression aliasRe(QStringLiteral("^(=?)([A-Z0-9/]+)(?:\\((\\d+)\\))?(?:\\[(\\d+)\\])?.*$"));
    while (!csv.atEnd()) {
        QString line = QString::fromLatin1(csv.readLine()).trimmed();
        if (line.endsWith(QLatin1Char(';')))
            line.chop(1);
        const QStringList f = line.split(QLatin1Char(','));
        if (f.size() < 10)
            continue;
        Entity e;
        e.waeOnly = f[0].startsWith(QLatin1Char('*'));
        e.prefix = e.waeOnly ? f[0].mid(1) : f[0];
        e.english = f[1];
        e.name = french.value(f[0]).toString(e.english);
        e.dxcc = f[2].toInt();
        e.continent = f[3];
        e.cq = f[4].toInt();
        e.itu = f[5].toInt();
        e.lat = f[6].toDouble();
        e.lon = -f[7].toDouble();                  // the file counts west as positive
        e.utcOffset = -f[8].toDouble();
        const int index = int(m_entities.size());
        const QStringList aliases = f[9].split(QLatin1Char(' '), Qt::SkipEmptyParts);
        for (const QString &a : aliases) {
            const auto m = aliasRe.match(a);
            if (!m.hasMatch())
                continue;
            const Alias alias{index, m.captured(3).isEmpty() ? e.cq : m.captured(3).toInt(),
                              m.captured(4).isEmpty() ? e.itu : m.captured(4).toInt()};
            if (m.captured(1).isEmpty()) {
                m_prefixes.insert(m.captured(2), alias);
                e.aliases << m.captured(2);
            } else {
                m_calls.insert(m.captured(2), alias);
            }
        }
        m_entities << e;
    }
    return !m_entities.isEmpty();
}

CallInfo CallsignLookup::longest(const QString &part) const
{
    for (int n = int(part.size()); n > 0; --n) {
        const auto it = m_prefixes.constFind(part.left(n));
        if (it != m_prefixes.constEnd())
            return {it->entity, it->cq, it->itu, it.key()};
    }
    return {};
}

CallInfo CallsignLookup::find(const QString &text) const
{
    const QString call = text.simplified().remove(QLatin1Char(' ')).toUpper();
    if (call.isEmpty())
        return {};
    const auto exact = m_calls.constFind(call);
    if (exact != m_calls.constEnd())
        return {exact->entity, exact->cq, exact->itu, call};

    QStringList parts = call.split(QLatin1Char('/'), Qt::SkipEmptyParts);
    if (parts.isEmpty())
        return {};
    if (parts.size() > 1) {
        // At sea or in the air: no entity.
        if (parts.contains(QStringLiteral("MM")) || parts.contains(QStringLiteral("AM")))
            return {};
        static const QStringList suffixes = {QStringLiteral("P"), QStringLiteral("M"), QStringLiteral("A"), QStringLiteral("QRP"),
                                             QStringLiteral("QRPP"), QStringLiteral("LH"), QStringLiteral("B"), QStringLiteral("R")};
        QStringList kept;
        for (int i = 0; i < parts.size(); ++i) {
            bool number = false;
            parts[i].toInt(&number);
            if (i > 0 && (number || suffixes.contains(parts[i])))
                continue;
            kept << parts[i];
        }
        // "FO/F4XYZ" or "F4XYZ/FO": the shorter part is the visited country.
        QString best = kept.first();
        for (const QString &p : std::as_const(kept)) {
            if (p.size() < best.size() && longest(p).entity >= 0)
                best = p;
        }
        const auto known = m_calls.constFind(best);
        if (known != m_calls.constEnd())
            return {known->entity, known->cq, known->itu, best};
        return longest(best);
    }
    return longest(call);
}
