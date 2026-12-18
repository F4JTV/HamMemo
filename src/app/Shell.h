// SPDX-License-Identifier: GPL-3.0-or-later
// Lets any page open another one or show a short message without knowing the window.
#pragma once

#include "Platform.h"

#include <QJSValue>
#include <QObject>
#include <QtQml/qqmlregistration.h>

class Shell : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Shell(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void open(const QString &target, const QString &argument) { emit openRequested(target, argument); }
    // undo: function called by the "Annuler" button of the message, or null.
    Q_INVOKABLE void message(const QString &text, const QJSValue &undo) { emit messageRequested(text, undo); }
    Q_INVOKABLE void copy(const QString &text)
    {
        Platform().copy(text);
        emit messageRequested(tr("Copié : %1").arg(text), QJSValue(QJSValue::NullValue));
    }

signals:
    void openRequested(const QString &target, const QString &argument);
    void messageRequested(const QString &text, const QJSValue &undo);
};
