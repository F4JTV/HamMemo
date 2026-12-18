// SPDX-License-Identifier: GPL-3.0-or-later
// DXCC entity of a call sign or prefix, from the AD1C country file (cty.csv).
#pragma once

#include <QHash>
#include <QString>
#include <QVector>

struct Entity {
    QString prefix;        // primary prefix, "*" removed
    QString name;          // French name
    QString english;
    QString continent;
    int dxcc = 0;
    int cq = 0, itu = 0;
    double lat = 0, lon = 0;   // degrees, east positive
    double utcOffset = 0;      // hours, standard time, east positive
    bool waeOnly = false;      // counts for the WAE award, not for DXCC
    QStringList aliases;       // prefixes only, without exact calls
};

struct CallInfo {
    int entity = -1;           // index in entities(), -1 when unknown
    int cq = 0, itu = 0;       // zones of this very prefix
    QString matched;           // prefix that gave the answer
};

class CallsignLookup
{
public:
    bool load(const QString &csvPath, const QString &frenchNamesPath);
    const QVector<Entity> &entities() const { return m_entities; }
    CallInfo find(const QString &callsign) const;

private:
    struct Alias { int entity; int cq; int itu; };
    CallInfo longest(const QString &part) const;

    QVector<Entity> m_entities;
    QHash<QString, Alias> m_prefixes;
    QHash<QString, Alias> m_calls;
};
