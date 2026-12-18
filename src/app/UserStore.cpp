// SPDX-License-Identifier: GPL-3.0-or-later
#include "UserStore.h"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QSaveFile>
#include <QStandardPaths>
#include <QUuid>

using namespace Qt::StringLiterals;

QString UserStore::defaultFile()
{
    const QString forced = qEnvironmentVariable("HAMMEMO_DATA_DIR");
    if (!forced.isEmpty())
        return forced + u"/hammemo.json"_s;
#ifdef Q_OS_WIN
    // Portable version: a portable.txt file next to the program keeps the data there.
    const QString app = QCoreApplication::applicationDirPath();
    if (QFileInfo::exists(app + u"/portable.txt"_s))
        return app + u"/data/hammemo.json"_s;
#endif
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + u"/hammemo.json"_s;
}

UserStore::UserStore(QObject *parent) : UserStore(defaultFile(), parent) {}

UserStore::UserStore(const QString &file, QObject *parent) : QObject(parent), m_file(file)
{
    m_timer.setSingleShot(true);
    m_timer.setInterval(400);
    connect(&m_timer, &QTimer::timeout, this, &UserStore::save);
    load();
}

UserStore::~UserStore()
{
    if (m_timer.isActive())
        save();
}

static QVariantList objects(const QJsonValue &v, const QString &key)
{
    QVariantList list;
    const QJsonArray array = v.toArray();
    for (const QJsonValue &x : array) {
        if (x.isObject() && !x[key].toString().isEmpty())
            list << x.toObject().toVariantMap();
    }
    return list;
}

void UserStore::load()
{
    QFile f(m_file);
    if (!f.open(QIODevice::ReadOnly))
        return;
    QJsonParseError error;
    const QJsonObject o = QJsonDocument::fromJson(f.readAll(), &error).object();
    f.close();
    if (error.error != QJsonParseError::NoError) {
        // Keep the damaged file aside instead of overwriting it at the next change.
        const QString kept = m_file + u".damaged"_s;
        QFile::remove(kept);
        QFile::rename(m_file, kept);
        qWarning("%s is damaged, kept as %s", qPrintable(m_file), qPrintable(kept));
        return;
    }
    m_settings = o.value(u"settings"_s).toObject();
    const QJsonArray favorites = o.value(u"favorites"_s).toArray();
    for (const QJsonValue &v : favorites)
        m_favorites << v.toString();
    m_profiles = objects(o.value(u"profiles"_s), u"name"_s);
    m_notes = objects(o.value(u"notes"_s), u"id"_s);
}

QJsonObject UserStore::toJson(bool withSettings) const
{
    QJsonObject o{{u"format"_s, u"hammemo"_s}, {u"version"_s, 1},
                  {u"favorites"_s, QJsonArray::fromStringList(m_favorites)},
                  {u"profiles"_s, QJsonArray::fromVariantList(m_profiles)},
                  {u"notes"_s, QJsonArray::fromVariantList(m_notes)}};
    if (withSettings)
        o[u"settings"_s] = m_settings;
    return o;
}

bool UserStore::save()
{
    m_timer.stop();
    QDir().mkpath(QFileInfo(m_file).absolutePath());
    QSaveFile f(m_file);
    const QByteArray data = QJsonDocument(toJson(true)).toJson();
    if (!f.open(QIODevice::WriteOnly) || f.write(data) != data.size() || !f.commit()) {
        emit saveFailed(f.errorString());
        return false;
    }
    return true;
}

void UserStore::set(const QString &key, const QJsonValue &value)
{
    if (m_settings.value(key) == value)
        return;
    m_settings[key] = value;
    m_timer.start();
    emit settingsChanged();
}

void UserStore::toggleFavorite(const QString &id)
{
    if (!m_favorites.removeOne(id))
        m_favorites << id;
    m_timer.start();
    emit favoritesChanged();
}

static int indexOf(const QVariantList &list, const QString &key, const QString &value)
{
    for (int i = 0; i < list.size(); ++i) {
        if (list[i].toMap().value(key).toString() == value)
            return i;
    }
    return -1;
}

static void upsert(QVariantList &list, const QString &key, const QVariantMap &item)
{
    const int i = indexOf(list, key, item.value(key).toString());
    if (i < 0)
        list << item;
    else
        list[i] = item;
}

void UserStore::saveProfile(const QVariantMap &profile)
{
    if (profile.value(u"name"_s).toString().trimmed().isEmpty())
        return;
    upsert(m_profiles, u"name"_s, profile);
    m_timer.start();
    emit profilesChanged();
}

void UserStore::removeProfile(const QString &name)
{
    const int i = indexOf(m_profiles, u"name"_s, name);
    if (i < 0)
        return;
    m_profiles.removeAt(i);
    m_timer.start();
    emit profilesChanged();
}

QString UserStore::saveNote(const QVariantMap &note)
{
    QVariantMap n = note;
    if (n.value(u"id"_s).toString().isEmpty())
        n[u"id"_s] = QUuid::createUuid().toString(QUuid::WithoutBraces);
    upsert(m_notes, u"id"_s, n);
    m_timer.start();
    emit notesChanged();
    return n.value(u"id"_s).toString();
}

void UserStore::removeNote(const QString &id)
{
    const int i = indexOf(m_notes, u"id"_s, id);
    if (i < 0)
        return;
    m_notes.removeAt(i);
    m_timer.start();
    emit notesChanged();
}

// Android hands over content:// addresses, which QFile opens as they are.
static QString localName(const QUrl &url)
{
    return url.isLocalFile() ? url.toLocalFile() : url.toString();
}

QString UserStore::exportTo(const QUrl &url)
{
    QFile f(localName(url));
    const QByteArray data = QJsonDocument(toJson(false)).toJson();
    if (!f.open(QIODevice::WriteOnly | QIODevice::Truncate) || f.write(data) != data.size())
        return tr("Écriture impossible : %1").arg(f.errorString());
    f.close();
    return {};
}

QString UserStore::importFrom(const QUrl &url)
{
    QFile f(localName(url));
    if (!f.open(QIODevice::ReadOnly))
        return tr("Lecture impossible : %1").arg(f.errorString());
    const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
    if (o.value(u"format"_s).toString() != u"hammemo"_s)
        return tr("Ce fichier n'est pas une sauvegarde HamMemo.");
    const QVariantList profiles = objects(o.value(u"profiles"_s), u"name"_s);
    const QVariantList notes = objects(o.value(u"notes"_s), u"id"_s);
    for (const QVariant &p : profiles)
        upsert(m_profiles, u"name"_s, p.toMap());
    for (const QVariant &n : notes)
        upsert(m_notes, u"id"_s, n.toMap());
    const QJsonArray favorites = o.value(u"favorites"_s).toArray();
    for (const QJsonValue &v : favorites) {
        if (!v.toString().isEmpty() && !m_favorites.contains(v.toString()))
            m_favorites << v.toString();
    }
    m_importSummary = tr("%1 note(s) et %2 profil(s) importés").arg(notes.size()).arg(profiles.size());
    save();
    emit favoritesChanged();
    emit profilesChanged();
    emit notesChanged();
    return {};
}
