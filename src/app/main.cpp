// SPDX-License-Identifier: GPL-3.0-or-later
#include <QFontDatabase>
#include <QGuiApplication>
#include <QIcon>
#include <QLibraryInfo>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QSurfaceFormat>
#include <QTranslator>

#ifdef HAMMEMO_TOUR
#include "Tour.h"
#endif

using namespace Qt::StringLiterals;

int main(int argc, char *argv[])
{
    // Smooth edges for the icons and the diagrams.
    QSurfaceFormat format = QSurfaceFormat::defaultFormat();
    format.setSamples(4);
    QSurfaceFormat::setDefaultFormat(format);

    QGuiApplication app(argc, argv);
    QGuiApplication::setOrganizationName(u"HamMemo"_s);
    QGuiApplication::setApplicationName(u"HamMemo"_s);
    QGuiApplication::setApplicationVersion(QStringLiteral(HAMMEMO_VERSION));
    QGuiApplication::setDesktopFileName(u"hammemo"_s);
    QGuiApplication::setWindowIcon(QIcon(u":/icons/hammemo.png"_s));

    // The interface is in French: numbers and dialogs follow, whatever the system language.
    QLocale::setDefault(QLocale(QLocale::French, QLocale::France));
    QTranslator qtTexts;
    const QString folders[] = {QLibraryInfo::path(QLibraryInfo::TranslationsPath),
                               QCoreApplication::applicationDirPath() + u"/translations"_s};
    for (const QString &folder : folders) {
        // windeployqt merges the catalogues into qt_fr.qm, Linux packages keep qtbase_fr.qm.
        if (qtTexts.load(u"qtbase_fr"_s, folder) || qtTexts.load(u"qt_fr"_s, folder)) {
            QCoreApplication::installTranslator(&qtTexts);
            break;
        }
    }

    for (const QString &file : {u"Barlow-Regular"_s, u"Barlow-SemiBold"_s, u"B612-Regular"_s}) {
        if (QFontDatabase::addApplicationFont(u":/fonts/%1.ttf"_s.arg(file)) < 0)
            qWarning("Font %s not loaded", qPrintable(file));
    }
    QQuickStyle::setStyle(u"Basic"_s);

    QQmlApplicationEngine engine;
    engine.addImportPath(u"qrc:/qt/qml"_s);        // implicit from Qt 6.5
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreated, &app, [](QObject *object) {
        if (!object)
            QCoreApplication::exit(1);
    }, Qt::QueuedConnection);

#ifdef HAMMEMO_TOUR
    if (qEnvironmentVariableIsSet("HAMMEMO_TOUR"))
        return runTour(app, engine, qEnvironmentVariable("HAMMEMO_TOUR"));
#endif
    engine.load(QUrl(u"qrc:/qt/qml/HamMemo/Main.qml"_s));
    return QGuiApplication::exec();
}
