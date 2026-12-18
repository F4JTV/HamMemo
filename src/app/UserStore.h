// SPDX-License-Identifier: GPL-3.0-or-later
// What belongs to the user: settings, favourites, station profiles, notes. One JSON file.
#pragma once

#include <QJsonObject>
#include <QObject>
#include <QTimer>
#include <QUrl>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class UserStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString theme READ theme WRITE setTheme NOTIFY settingsChanged)        // system, light, dark
    Q_PROPERTY(QString zone READ zone WRITE setZone NOTIFY settingsChanged)
    Q_PROPERTY(QString locator READ locator WRITE setLocator NOTIFY settingsChanged)
    Q_PROPERTY(double textScale READ textScale WRITE setTextScale NOTIFY settingsChanged)
    Q_PROPERTY(QVariantMap lastLink READ lastLink WRITE setLastLink NOTIFY settingsChanged)  // ERP page inputs
    Q_PROPERTY(QStringList favorites READ favorites NOTIFY favoritesChanged)
    Q_PROPERTY(QVariantList profiles READ profiles NOTIFY profilesChanged)
    Q_PROPERTY(QVariantList notes READ notes NOTIFY notesChanged)

public:
    explicit UserStore(QObject *parent = nullptr);
    explicit UserStore(const QString &file, QObject *parent = nullptr);
    ~UserStore() override;

    QString theme() const { return m_settings.value(QStringLiteral("theme")).toString(QStringLiteral("system")); }
    QString zone() const { return m_settings.value(QStringLiteral("zone")).toString(QStringLiteral("FR-MET")); }
    QString locator() const { return m_settings.value(QStringLiteral("locator")).toString(); }
    double textScale() const { return m_settings.value(QStringLiteral("textScale")).toDouble(1.0); }
    QVariantMap lastLink() const { return m_settings.value(QStringLiteral("lastLink")).toObject().toVariantMap(); }
    void setTheme(const QString &v) { set(QStringLiteral("theme"), v); }
    void setZone(const QString &v) { set(QStringLiteral("zone"), v); }
    void setLocator(const QString &v) { set(QStringLiteral("locator"), v.trimmed()); }
    void setTextScale(double v) { set(QStringLiteral("textScale"), v); }
    void setLastLink(const QVariantMap &v) { set(QStringLiteral("lastLink"), QJsonObject::fromVariantMap(v)); }

    QStringList favorites() const { return m_favorites; }
    QVariantList profiles() const { return m_profiles; }
    QVariantList notes() const { return m_notes; }

    Q_INVOKABLE void toggleFavorite(const QString &pageId);
    Q_INVOKABLE void saveProfile(const QVariantMap &profile);             // same name: replaced
    Q_INVOKABLE void removeProfile(const QString &name);
    Q_INVOKABLE QString saveNote(const QVariantMap &note);                // returns the id
    Q_INVOKABLE void removeNote(const QString &id);

    // Both return an empty string on success, else the reason.
    Q_INVOKABLE QString exportTo(const QUrl &file);
    Q_INVOKABLE QString importFrom(const QUrl &file);
    Q_INVOKABLE QString lastImportSummary() const { return m_importSummary; }
    QString file() const { return m_file; }
    bool save();

signals:
    void settingsChanged();
    void favoritesChanged();
    void profilesChanged();
    void notesChanged();
    void saveFailed(const QString &reason);

private:
    void set(const QString &key, const QJsonValue &value);
    void load();
    QJsonObject toJson(bool withSettings) const;
    static QString defaultFile();

    QString m_file, m_importSummary;
    QJsonObject m_settings;
    QStringList m_favorites;
    QVariantList m_profiles, m_notes;
    QTimer m_timer;
};
