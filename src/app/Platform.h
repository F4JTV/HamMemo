// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class Platform : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool mobile READ mobile CONSTANT)
    Q_PROPERTY(bool systemDark READ systemDark NOTIFY systemDarkChanged)
    Q_PROPERTY(QString version READ version CONSTANT)
    Q_PROPERTY(QString qtVersion READ qtVersion CONSTANT)
    Q_PROPERTY(QUrl documentsFolder READ documentsFolder CONSTANT)

public:
    explicit Platform(QObject *parent = nullptr);
    bool mobile() const;
    bool systemDark() const;
    QString version() const;
    QString qtVersion() const;
    QUrl documentsFolder() const;
    Q_INVOKABLE void copy(const QString &text) const;
    // Colour of the Android status bar icons; does nothing elsewhere.
    Q_INVOKABLE void setDarkTheme(bool dark) const;

signals:
    void systemDarkChanged();
};
