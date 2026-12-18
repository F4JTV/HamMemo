// SPDX-License-Identifier: GPL-3.0-or-later
#include "Tour.h"

#include "Database.h"
#include "Gps.h"
#include "UserStore.h"

#include <QDir>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <functional>
#include <QInputMethodEvent>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickWindow>

using namespace Qt::StringLiterals;

static QStringList s_warnings;
static QString s_where;
static void record(QtMsgType type, const QMessageLogContext &, const QString &text)
{
    fprintf(stderr, "[%s] %s\n", qPrintable(s_where), qPrintable(text));
    if (type != QtDebugMsg && type != QtInfoMsg)
        s_warnings << s_where + u": "_s + text;
}

static void settle(int ms)
{
    QElapsedTimer t;
    t.start();
    while (t.elapsed() < ms)
        QCoreApplication::processEvents(QEventLoop::AllEvents, 20);
}

int runTour(QGuiApplication &, QQmlApplicationEngine &engine, const QString &folder)
{
    qInstallMessageHandler(record);
    QDir().mkpath(folder);
    engine.load(QUrl(u"qrc:/qt/qml/HamMemo/Main.qml"_s));
    if (engine.rootObjects().isEmpty())
        return 1;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    auto *view = window->findChild<QQuickItem *>(u"view"_s);
    auto *store = engine.singletonInstance<UserStore *>(qmlTypeId("HamMemo", 1, 0, "UserStore"));
    auto *db = engine.singletonInstance<Database *>(qmlTypeId("HamMemo", 1, 0, "Database"));
    if (!view || !store || !db)
        return 2;

    const QString only = qEnvironmentVariable("HAMMEMO_TOUR_ONLY");
    int pictures = 0;
    auto shoot = [&](const QString &name) {
        s_where = name;
        settle(qEnvironmentVariableIsSet("HAMMEMO_TOUR_SLOW") ? 1200 : 120);
        const QImage image = window->grabWindow();
        if (image.isNull() || !image.save(folder + u'/' + name + u".png"_s))
            s_warnings << name + u": no picture"_s;
        ++pictures;
    };
    auto open = [&](const QString &target, const QString &argument = {}) {
        s_where = target;
        QMetaObject::invokeMethod(view, "openTarget", Q_ARG(QString, target), Q_ARG(QString, argument));
    };

    store->setZone(u"FR-MET"_s);
    store->setLocator(u"JN33"_s);
    store->saveNote({{u"id"_s, u"tour-note"_s}, {u"title"_s, u"Relais exemple"_s}, {u"hz"_s, 145.7e6}, {u"shift"_s, u"-0,6 MHz"_s}, {u"tone"_s, u"CTCSS 88,5"_s}, {u"mode"_s, u"FM"_s}, {u"text"_s, u"Note de démonstration"_s}});
    store->toggleFavorite(u"qcode"_s);

    struct Pass { QString name; QSize size; QString theme; double scale; };
    const QVector<Pass> passes = {{u"phone-light"_s, {412, 892}, u"light"_s, 1}, {u"phone-dark"_s, {412, 892}, u"dark"_s, 1},
                                  {u"desktop-light"_s, {1200, 820}, u"light"_s, 1}, {u"desktop-dark"_s, {1200, 820}, u"dark"_s, 1},
                                  {u"small-large-text"_s, {360, 640}, u"light"_s, 1.3}};
    for (const Pass &pass : passes) {
        if (!only.isEmpty() && !pass.name.contains(only))
            continue;
        window->resize(pass.size);
        store->setTheme(pass.theme);
        store->setTextScale(pass.scale);
        settle(300);
        const QString prefix = pass.name + u'-';
        for (const char *section : {"bands", "memo", "convert", "link", "mine"}) {
            s_where = QLatin1String(section);
            QMetaObject::invokeMethod(view, "show", Q_ARG(QString, QLatin1String(section)));
            shoot(prefix + u"section-"_s + QLatin1String(section));
        }
        for (const char *band : {"2200m", "160m", "60m", "40m", "20m", "10m", "2m", "70cm", "23cm", "3cm", "1.2mm"}) {
            open(u"band:"_s + QLatin1String(band), qstrcmp(band, "20m") == 0 ? u"14074000"_s : QString());
            shoot(prefix + u"band-"_s + QLatin1String(band));
        }
        const QVariantList pages = db->pages();
        const QString onlyPage = qEnvironmentVariable("HAMMEMO_TOUR_PAGE");
        for (const QVariant &p : pages) {
            if (!onlyPage.isEmpty() && p.toMap().value(u"id"_s) != onlyPage)
                continue;
            const QString id = p.toMap().value(u"id"_s).toString();
            open(id, id == u"qcode"_s ? u"QSY"_s : id == u"locator"_s ? u"JN18EU"_s : id == u"dxcc"_s ? u"JA1ABC"_s : QString());
            shoot(prefix + u"page-"_s + id);
        }
        view->setProperty("overlay", u"settings"_s);
        shoot(prefix + u"settings"_s);
        view->setProperty("overlay", u"search"_s);
        settle(100);
        if (auto *box = window->findChild<QQuickItem *>(u"searchBox"_s)) {
            box->setProperty("text", u"145.500"_s);
            QMetaObject::invokeMethod(box, "accepted");
        }
        shoot(prefix + u"search-result"_s);
    }
    // Predictive keyboards (Android) keep the last characters in composition until they commit them:
    // what the user sees must be what the program uses, before and after the commit.
    s_where = u"keyboard composition"_s;
    window->resize(412, 892);
    settle(200);
    QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);     // overlays from the passes above
    // The field the user can reach: overlays already closed may still wait for their deletion.
    // Walk the item tree: what Repeater and ListView create has no QObject parent to search through.
    std::function<QQuickItem *(QQuickItem *, const QString &)> find = [&](QQuickItem *item, const QString &name) -> QQuickItem * {
        if (!item->isVisible())
            return nullptr;
        if (item->objectName() == name)
            return item;
        for (QQuickItem *child : item->childItems())
            if (QQuickItem *found = find(child, name))
                return found;
        return nullptr;
    };
    auto live = [&](const QString &name) { return find(window->contentItem(), name); };
    auto compose = [&](QQuickItem *field, const QString &committed, const QString &composing) {
        field->forceActiveFocus();
        settle(30);
        QInputMethodEvent commit(QString(), {});
        commit.setCommitString(committed);
        QCoreApplication::sendEvent(field, &commit);
        QInputMethodEvent preedit(composing, {});
        QCoreApplication::sendEvent(field, &preedit);
        settle(80);
    };
    auto finish = [&](QQuickItem *field) {
        QInputMethodEvent commit(QString(), {});
        commit.setCommitString(field->property("preeditText").toString());
        QCoreApplication::sendEvent(field, &commit);
        settle(80);
    };
    auto expect = [&](const QString &what, const QVariant &got, const QVariant &wanted) {
        if (got != wanted)
            s_warnings << u"keyboard composition, %1: got \"%2\", expected \"%3\""_s.arg(what, got.toString(), wanted.toString());
    };
    view->setProperty("overlay", u"settings"_s);
    settle(150);
    QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);
    if (auto *box = live(u"locatorBox"_s)) {
        box->setProperty("text", QString());
        compose(box, u"JN33R"_s, u"U"_s);
        expect(u"locator while composing"_s, store->locator(), u"JN33RU"_s);
        finish(box);
        expect(u"locator after the commit"_s, store->locator(), u"JN33RU"_s);
        expect(u"locator field after the commit"_s, box->property("text"), u"JN33RU"_s);
    } else {
        s_warnings << u"keyboard composition: no locator field"_s;
    }
    view->setProperty("overlay", QString());
    QMetaObject::invokeMethod(view, "show", Q_ARG(QString, u"link"_s));
    settle(150);
    auto *powerField = live(u"powerField"_s);
    auto *power = live(u"powerFieldInput"_s);
    if (powerField && power) {
        powerField->setProperty("unitIndex", 0);
        power->setProperty("text", QString());
        compose(power, u"4"_s, u"5"_s);
        expect(u"power while composing"_s, powerField->property("value"), 45.0);
        settle(1000);
        expect(u"power remembered"_s, store->property("lastLink").toMap().value(u"power"_s), u"45"_s);
        finish(power);
        expect(u"power after the commit"_s, powerField->property("value"), 45.0);
    } else {
        s_warnings << u"keyboard composition: no power field"_s;
    }
    QMetaObject::invokeMethod(view, "show", Q_ARG(QString, u"mine"_s));
    settle(150);
    if (auto *mine = live(u"mineSection"_s)) {
        QMetaObject::invokeMethod(mine, "edit", Q_ARG(QVariant, QVariant(QVariantMap())));
        settle(150);
        auto *title = live(u"noteTitle"_s);
        auto *body = live(u"noteBody"_s);
        auto *save = live(u"noteSave"_s);
        if (title && body && save) {
            compose(title, u"Relais compos"_s, u"é"_s);
            compose(body, u"Texte en cour"_s, u"s"_s);
            QMetaObject::invokeMethod(save, "clicked");
            settle(150);
            bool found = false;
            for (const QVariant &n : store->property("notes").toList()) {
                const QVariantMap m = n.toMap();
                if (m.value(u"title"_s) == u"Relais composé"_s) {
                    found = true;
                    expect(u"note text"_s, m.value(u"text"_s), u"Texte en cours"_s);
                }
            }
            if (!found)
                s_warnings << u"keyboard composition: note title saved without its last character"_s;
        } else {
            s_warnings << u"keyboard composition: note editor not found"_s;
        }
    } else {
        s_warnings << u"keyboard composition: no notes section"_s;
    }
    view->setProperty("overlay", u"search"_s);
    settle(150);
    QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);
    if (auto *box = live(u"searchBox"_s)) {
        box->setProperty("text", QString());
        compose(box, u"QS"_s, u"Y"_s);
        settle(250);
        QQuickItem *page = box;
        while (page && !page->property("pending").isValid())
            page = page->parentItem();
        expect(u"search while composing"_s, page ? page->property("pending") : QVariant(), u"QSY"_s);
    } else {
        s_warnings << u"keyboard composition: no search field"_s;
    }
    view->setProperty("overlay", QString());

    // Coordinates: each format read back, and a change of format that keeps the position.
    s_where = u"coordinates"_s;
    window->resize(412, 2300);
    open(u"coords"_s);
    settle(200);
    auto *coordinates = live(u"coordinatesPage"_s);
    auto *coordinatesBox = live(u"coordinatesBox"_s);
    auto rowValue = [&](const QString &id) {
        for (const QVariant &v : coordinates->property("rows").toList())
            if (v.toMap().value(u"id"_s) == id)
                return v.toMap().value(u"value"_s).toString().replace(QChar(0xa0), u' ');
        return QString();
    };
    if (coordinates && coordinatesBox) {
        const QList<QPair<QString, QString>> inputs = {
            {u"deg"_s, u"43.70312, 7.2625"_s}, {u"utm"_s, u"32T 360004 4840367"_s}, {u"mgrs"_s, u"32T LP 60003 40366"_s},
            {u"l93"_s, u"1043493 6298617"_s}, {u"l2e"_s, u"997317 1868154"_s}, {u"dfci"_s, u"LD86K4.3"_s},
            {u"loc"_s, u"JN33pq18mr"_s}, {u"gars"_s, u"375MD41"_s}};
        for (const auto &[kind, text] : inputs) {
            coordinates->setProperty("kind", kind);
            coordinatesBox->setProperty("text", text);
            settle(60);
            if (!coordinates->property("position").toMap().value(u"ok"_s).toBool())
                s_warnings << u"coordinates: %1 \"%2\" not read"_s.arg(kind, text);
            else if (kind != u"gars"_s && rowValue(u"loc"_s).left(6) != u"JN33PQ"_s)
                s_warnings << u"coordinates: %1 \"%2\" gives %3"_s.arg(kind, text, rowValue(u"loc"_s));
        }
        coordinates->setProperty("kind", u"deg"_s);
        coordinatesBox->setProperty("text", u"43.70312, 7.2625"_s);
        settle(60);
        QMetaObject::invokeMethod(coordinates, "pick", Q_ARG(QString, u"mgrs"_s));
        settle(60);
        if (coordinatesBox->property("text").toString().replace(QChar(0xa0), u' ') != u"32T LP 60003 40366"_s)
            s_warnings << u"coordinates: the change of format gives \"%1\""_s.arg(coordinatesBox->property("text").toString());
        if (rowValue(u"dd"_s) != u"43.703120, 7.262500"_s)
            s_warnings << u"coordinates: the change of format moved the position to %1"_s.arg(rowValue(u"dd"_s));
        if (rowValue(u"dfci"_s) != u"LD86K4.3"_s)
            s_warnings << u"coordinates: DFCI \"%1\""_s.arg(rowValue(u"dfci"_s));
        // Positions of the device, as Gps gives them: in the chosen format while it has one.
        if (auto *gps = engine.singletonInstance<Gps *>(qmlTypeId("HamMemo", 1, 0, "Gps"))) {
            coordinates->setProperty("kind", u"utm"_s);
            emit gps->located(43.70312, 7.2625, 35, 0);
            settle(60);
            const QString note = coordinates->property("gpsNote").toString();
            if (coordinatesBox->property("text").toString() != u"32T 360004 4840367"_s || !note.contains(u"35 m"_s))
                s_warnings << u"coordinates: device position shown as \"%1\" (%2)"_s.arg(coordinatesBox->property("text").toString(), note);
            coordinates->setProperty("kind", u"l93"_s);
            emit gps->located(40.4168, -3.7038, 12, 240);                                  // Madrid: no Lambert 93
            settle(60);
            if (coordinates->property("kind").toString() != u"deg"_s || !coordinates->property("gpsNote").toString().contains(u"4 min"_s))
                s_warnings << u"coordinates: device position outside France shown as \"%1\""_s.arg(coordinatesBox->property("text").toString());
            coordinates->setProperty("kind", u"deg"_s);
            coordinatesBox->setProperty("text", u"43.70312, 7.2625"_s);
            settle(60);
        }
        shoot(u"coordinates-phone"_s);
        window->resize(1200, 1500);
        settle(150);
        shoot(u"coordinates-desktop"_s);
        coordinates->setProperty("kind", u"deg"_s);
        coordinatesBox->setProperty("text", u"43,7 N 7,2 X"_s);
        shoot(u"coordinates-error"_s);
    } else {
        s_warnings << u"coordinates: page not found"_s;
    }

    // The other zones, for bands that are closed there or have other limits.
    for (const QVariant &z : db->zones()) {
        store->setZone(z.toMap().value(u"id"_s).toString());
        for (const char *band : {"160m", "80m", "4m", "1.35m", "13cm", "9cm"})
            open(u"band:"_s + QLatin1String(band));
        settle(60);
    }
    fprintf(stderr, "Tour: %d pictures, %d warning(s)\n", pictures, int(s_warnings.size()));
    for (const QString &w : std::as_const(s_warnings))
        fprintf(stderr, "  %s\n", qPrintable(w));
    return s_warnings.isEmpty() ? 0 : 3;
}
