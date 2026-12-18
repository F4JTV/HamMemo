// SPDX-License-Identifier: GPL-3.0-or-later
#include "SearchEngine.h"

#include "Database.h"
#include "Format.h"
#include "RadioMath.h"

#include <QRegularExpression>

#include <algorithm>
#include <cmath>

using namespace Qt::StringLiterals;

static bool wholeWord(const QString &text, const QString &word)
{
    for (int i = int(text.indexOf(word)); i >= 0; i = int(text.indexOf(word, i + 1))) {
        const int end = i + int(word.size());
        if ((i == 0 || !text[i - 1].isLetterOrNumber()) && (end == text.size() || !text[end].isLetterOrNumber()))
            return true;
    }
    return false;
}

void SearchEngine::build()
{
    m_entries.clear();
    if (!m_db)
        return;
    auto add = [this](const QString &title, const QString &subtitle, const QString &lead, const QString &target,
                      const QString &argument, const QString &extra, int weight) {
        QString all = lead + u' ' + title;
        if (all.contains(u'-'))
            all += u' ' + QString(title).remove(u'-');      // "smetre" finds "S-mètre"
        m_entries << Entry{title, subtitle, lead, target, argument, format::fold(all).trimmed(),
                           format::fold(subtitle + u' ' + extra), weight};
    };
    const QVariantList pages = m_db->pages();
    for (const QVariant &v : pages) {
        const QVariantMap p = v.toMap();
        add(p[u"title"_s].toString(), p[u"group"_s].toString(), {}, p[u"id"_s].toString(), {}, p[u"words"_s].toString(), 30);
        const QString sheetId = p[u"sheet"_s].toString();
        if (sheetId.isEmpty())
            continue;
        const QVariantMap sheet = m_db->sheet(sheetId);
        const QVariantList sections = sheet[u"sections"_s].toList();
        for (const QVariant &sv : sections) {
            const QVariantMap s = sv.toMap();
            const QVariantList rows = s[u"rows"_s].toList();
            for (const QVariant &rv : rows) {
                const QVariantList r = rv.toList();
                const QString lead = r.value(0).toString();
                add(r.value(1).toString(), p[u"title"_s].toString() + u", "_s + s[u"title"_s].toString(), lead,
                    p[u"id"_s].toString(), lead, r.value(2).toString(), 10);
            }
        }
    }
    const QVariantList countries = m_db->countries({});
    for (const QVariant &v : countries) {
        const QVariantMap c = v.toMap();
        add(c[u"name"_s].toString(), tr("Pays DXCC, zone CQ %1").arg(c[u"cq"_s].toInt()), c[u"prefix"_s].toString(),
            u"dxcc"_s, c[u"prefix"_s].toString(), c[u"english"_s].toString(), 8);
    }
    const QVariantList spots = m_db->spots({u"num"_s, u"act"_s, u"urg"_s, u"sat"_s, u"eta"_s, u"bal"_s}, 0);
    for (const QVariant &v : spots) {
        const QVariantMap s = v.toMap();
        const QString cat = s[u"cat"_s].toString();
        add(s[u"name"_s].toString(), s[u"note"_s].toString(), s[u"label"_s].toString(),
            cat == u"num"_s ? u"digital"_s : cat == u"bal"_s ? u"ncdxf"_s : u"activity"_s, {}, {}, 9);
    }
}

double SearchEngine::parseFrequency(const QString &text)
{
    static const QRegularExpression re(u"^\\s*([0-9][0-9\\s\u00a0]*(?:[.,][0-9]+)?)\\s*(k|m|g|khz|mhz|ghz|hz)?\\s*$"_s,
                                       QRegularExpression::CaseInsensitiveOption);
    const auto m = re.match(text);
    if (!m.hasMatch())
        return radio::nan();
    const double v = format::parse(m.captured(1));
    if (!std::isfinite(v) || v <= 0)
        return radio::nan();
    const QString unit = m.captured(2).toLower();
    if (unit == u"hz"_s) return v;
    if (unit.startsWith(u'k')) return v * 1e3;
    if (unit.startsWith(u'm')) return v * 1e6;
    if (unit.startsWith(u'g')) return v * 1e9;
    // Without a unit: kilohertz for whole HF numbers such as 14074 or 3760, megahertz otherwise.
    const bool whole = std::fabs(v - std::round(v)) < 1e-9;
    if (v >= 1800 && v < 30000 && (whole || v >= 3000)) {
        const bool microwave = (v >= 2300 && v <= 2450) || (v >= 5650 && v <= 5925) || (v >= 10000 && v <= 10500 && !whole);
        return microwave ? v * 1e6 : v * 1e3;
    }
    return v * 1e6;
}

QVariantList SearchEngine::search(const QString &query, const QString &zoneId, const QVariantList &notes)
{
    if (m_entries.isEmpty())
        build();
    QVariantList out;
    const QString trimmed = query.trimmed();
    if (trimmed.isEmpty() || !m_db)
        return out;
    auto push = [&out](const QString &kind, const QString &lead, const QString &title, const QString &subtitle,
                       const QString &target, const QString &argument) {
        out << QVariantMap{{u"kind"_s, kind}, {u"lead"_s, lead}, {u"title"_s, title}, {u"subtitle"_s, subtitle},
                           {u"target"_s, target}, {u"argument"_s, argument}};
    };

    // A frequency: its band, what the band plan says there, then the closest known activities.
    const double hz = parseFrequency(trimmed);
    if (std::isfinite(hz)) {
        const QVariantMap d = m_db->describe(hz, zoneId);
        const bool allowed = d[u"allowed"_s].toBool();
        const QString usage = d[u"usage"_s].toString();
        if (allowed || hz >= 1e5) {
            push(u"freq"_s, d[u"label"_s].toString(), d[u"text"_s].toString(), usage,
                 allowed ? u"band:"_s + d[u"band"_s].toString() : QString(), QString::number(hz, 'f', 0));
        }
        const int region = m_db->zone(zoneId).value(u"region"_s).toInt();
        const double span = hz < 30e6 ? 3000 : 13000;
        const QVariantList nearby = m_db->spotsBetween(hz - span, hz + span, region);
        for (const QVariant &v : nearby) {
            const QVariantMap s = v.toMap();
            push(u"spot"_s, s[u"label"_s].toString(), s[u"name"_s].toString(), s[u"note"_s].toString(),
                 s[u"cat"_s] == u"num"_s ? u"digital"_s : s[u"cat"_s] == u"bal"_s ? u"ncdxf"_s : u"activity"_s, {});
        }
    }

    // A locator or a call sign.
    static const QRegularExpression locator(u"^[A-R]{2}[0-9]{2}([A-X]{2}([0-9]{2})?)?$"_s, QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression call(u"^([A-Z0-9]{1,3}/)?([A-Z]{1,2}|[0-9][A-Z]|[A-Z][0-9])[0-9][A-Z0-9]*[A-Z](/[A-Z0-9]+)?$"_s,
                                         QRegularExpression::CaseInsensitiveOption);
    const bool isLocator = locator.match(trimmed).hasMatch();
    if (isLocator) {
        const auto p = radio::fromLocator(trimmed.toStdString());
        push(u"locator"_s, trimmed.toUpper(), tr("Locator"),
             tr("%1°, %2°").arg(format::fixed(p.lat, 3), format::fixed(p.lon, 3)), u"locator"_s, trimmed);
    }
    const QVariantMap country = !isLocator && call.match(trimmed).hasMatch() ? m_db->callsign(trimmed) : QVariantMap();

    // Text: every word must be found; matches in the title come first.
    const QStringList words = format::fold(trimmed).split(u' ', Qt::SkipEmptyParts);
    struct Hit { int score; int index; bool code; };
    QVector<Hit> hits;
    auto scoreOf = [&words](const QString &title, const QString &rest, int weight) {
        int score = weight;
        for (const QString &w : words) {
            if (title == w) score += 100;
            else if (wholeWord(title, w)) score += 70;
            else if (title.startsWith(w)) score += 60;
            else if (title.contains(u' ' + w)) score += 40;
            else if (title.contains(w)) score += w.size() > 2 ? 20 : -1000;
            else if (rest.startsWith(w) || rest.contains(u' ' + w)) score += 12;
            else if (w.size() > 2 && rest.contains(w)) score += 5;
            else return -1;
        }
        return score;
    };
    for (int i = 0; i < m_entries.size(); ++i) {
        const Entry &e = m_entries[i];
        int s = scoreOf(e.foldedTitle, e.foldedRest, e.weight);
        const bool code = s > 0 && words.size() == 1 && format::fold(e.lead) == words.first();
        if (code)
            s += 120;                               // "QSY", "JA", "J3E": the code itself
        if (s > 0)
            hits << Hit{s, i, code};
    }
    // The user's own notes outrank the built-in data.
    for (const QVariant &v : notes) {
        const QVariantMap n = v.toMap();
        const QString title = n[u"title"_s].toString();
        const double f = n[u"hz"_s].toDouble();
        const bool sameFrequency = std::isfinite(hz) && f > 0 && std::fabs(f - hz) < 1000;
        if (sameFrequency || scoreOf(format::fold(title), format::fold(n[u"text"_s].toString() + u' ' + n[u"tone"_s].toString()), 0) > 0)
            push(u"note"_s, f > 0 ? format::frequency(f) : QString(), title, n[u"text"_s].toString(), u"notes"_s, n[u"id"_s].toString());
    }
    std::stable_sort(hits.begin(), hits.end(), [](const Hit &a, const Hit &b) { return a.score > b.score; });
    // "J3E" is both an emission class and a possible call sign: the known code comes first.
    auto pushCountry = [&] {
        if (!country.isEmpty()) {
            push(u"call"_s, trimmed.toUpper(), country[u"name"_s].toString(),
                 tr("%1, zone CQ %2, zone UIT %3").arg(country[u"continent"_s].toString()).arg(country[u"cq"_s].toInt()).arg(country[u"itu"_s].toInt()),
                 u"dxcc"_s, trimmed.toUpper());
        }
    };
    if (hits.isEmpty() || !hits.first().code)
        pushCountry();
    for (int i = 0; i < std::min<int>(60, int(hits.size())); ++i) {
        const Entry &e = m_entries[hits[i].index];
        if (i == 1 && hits.first().code)
            pushCountry();
        push(e.argument.isEmpty() && e.lead.isEmpty() ? u"page"_s : u"line"_s, e.lead, e.title, e.subtitle, e.target, e.argument);
    }
    if (hits.size() == 1 && hits.first().code)
        pushCountry();
    return out;
}
