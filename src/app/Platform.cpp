// SPDX-License-Identifier: GPL-3.0-or-later
#include "Platform.h"

#include <QClipboard>
#include <QCoreApplication>
#include <QGuiApplication>
#include <QPalette>
#include <QStandardPaths>
#include <QStyleHints>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#endif

Platform::Platform(QObject *parent) : QObject(parent)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, this, &Platform::systemDarkChanged);
#endif
}

bool Platform::mobile() const
{
#if defined(Q_OS_ANDROID) || defined(Q_OS_IOS)
    return true;
#else
    return false;
#endif
}

bool Platform::systemDark() const
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    const auto scheme = QGuiApplication::styleHints()->colorScheme();
    if (scheme != Qt::ColorScheme::Unknown)
        return scheme == Qt::ColorScheme::Dark;
#endif
    return QGuiApplication::palette().color(QPalette::Window).lightness() < 128;
}

QString Platform::version() const { return QCoreApplication::applicationVersion(); }
QString Platform::qtVersion() const { return QString::fromLatin1(qVersion()); }

QUrl Platform::documentsFolder() const
{
    return QUrl::fromLocalFile(QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation));
}

void Platform::copy(const QString &text) const { QGuiApplication::clipboard()->setText(text); }

void Platform::setDarkTheme(bool dark) const
{
#ifdef Q_OS_ANDROID
    // Light icons on a dark page, dark icons on a light one.
    QNativeInterface::QAndroidApplication::runOnAndroidMainThread([dark] {
        const QJniObject activity = QNativeInterface::QAndroidApplication::context();
        const QJniObject window = activity.callObjectMethod("getWindow", "()Landroid/view/Window;");
        if (!window.isValid() || QNativeInterface::QAndroidApplication::sdkVersion() < 30)
            return;
        const QJniObject controller = window.callObjectMethod("getInsetsController", "()Landroid/view/WindowInsetsController;");
        constexpr jint lightBars = 0x8 | 0x10;     // APPEARANCE_LIGHT_STATUS_BARS | APPEARANCE_LIGHT_NAVIGATION_BARS
        if (controller.isValid())
            controller.callMethod<void>("setSystemBarsAppearance", "(II)V", dark ? 0 : lightBars, lightBars);
    });
#else
    Q_UNUSED(dark)
#endif
}
