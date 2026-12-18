// SPDX-License-Identifier: GPL-3.0-or-later
// One search box for everything: pages, memo lines, frequencies, call signs, locators.
#pragma once

#include "Database.h"

#include <QObject>
#include <QVariant>
#include <QVector>
#include <QtQml/qqmlregistration.h>


class SearchEngine : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(Database *database MEMBER m_db NOTIFY databaseChanged)

public:
    explicit SearchEngine(QObject *parent = nullptr) : QObject(parent) {}

    // Results: {title, subtitle, lead, kind, target, argument}. target is a page id, or "band:<id>".
    Q_INVOKABLE QVariantList search(const QString &query, const QString &zoneId, const QVariantList &notes = {});
    // Frequency typed by hand: "145.500", "14074", "7,1 MHz", "446.00625". NaN when it is not one.
    Q_INVOKABLE static double parseFrequency(const QString &text);

signals:
    void databaseChanged();

private:
    struct Entry { QString title, subtitle, lead, target, argument, foldedTitle, foldedRest; int weight; };
    void build();

    Database *m_db = nullptr;
    QVector<Entry> m_entries;
};
