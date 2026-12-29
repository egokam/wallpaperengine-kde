#pragma once
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QObject>
#include <QStandardPaths>
#include <QStringList>
#include <QUrl>

namespace wekde
{

class PluginInfo : public QObject {
    Q_OBJECT
    // CONSTANT: the cache path is synthesised from $XDG_CACHE_HOME and the
    // submodule name (see SceneObject::GetDefaultCachePath); both are fixed
    // at process start so there is no setter path and no signal to emit.
    Q_PROPERTY(QUrl cache_path READ cache_path CONSTANT)
    Q_PROPERTY(QString default_assets_path READ default_assets_path CONSTANT)
    Q_PROPERTY(QString default_project_path READ default_project_path CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)

public:
    explicit PluginInfo(QObject* parent = nullptr): QObject(parent) {}
    ~PluginInfo() override = default;

    QUrl    cache_path() const;
    QString default_assets_path() const {
        const QString dataHome =
            QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
        const QString configFile =
            QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) +
            QStringLiteral("/wallpaperengine-kde/assets-path");

        QStringList candidates;
        QFile       config(configFile);
        if (config.open(QIODevice::ReadOnly | QIODevice::Text))
            candidates.prepend(QString::fromUtf8(config.readAll()).trimmed());
        candidates << dataHome + QStringLiteral("/wallpaperengine-kde/assets")
                   << dataHome + QStringLiteral("/linux-wallpaperengine-kde/assets")
                   << dataHome + QStringLiteral("/Steam/steamapps/common/wallpaper_engine/assets")
                   << QDir::homePath() +
                          QStringLiteral("/.steam/steam/steamapps/common/wallpaper_engine/assets")
                   << QDir::homePath() +
                          QStringLiteral("/.var/app/com.valvesoftware.Steam/.local/share/Steam/"
                                         "steamapps/common/wallpaper_engine/assets");

        for (const QString& candidate : candidates) {
            if (candidate.isEmpty()) continue;
            const QFileInfo info(candidate);
            if (! info.isDir()) continue;
            const QString canonical = info.canonicalFilePath();
            if (QDir(canonical).exists(QStringLiteral("materials"))) return canonical;
        }
        return dataHome + QStringLiteral("/wallpaperengine-kde/assets");
    }

    QString default_project_path() const {
        const QString dataHome =
            QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
        const QString configFile =
            QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) +
            QStringLiteral("/wallpaperengine-kde/projects-path");
        QStringList candidates;
        QFile       config(configFile);
        if (config.open(QIODevice::ReadOnly | QIODevice::Text))
            candidates.prepend(QString::fromUtf8(config.readAll()).trimmed());
        candidates << dataHome + QStringLiteral("/Steam/steamapps/workshop/content/431960")
                   << QDir::homePath() +
                          QStringLiteral("/.steam/steam/steamapps/workshop/content/431960");

        const QDir        documents(QDir::homePath() + QStringLiteral("/Documents/wallpapers"));
        const QStringList installations = documents.entryList(
            { QStringLiteral("wallpaper-engine-*") }, QDir::Dirs | QDir::NoDotAndDotDot);
        for (const QString& installation : installations) {
            const QString base = documents.filePath(installation) + QStringLiteral("/projects");
            candidates << base + QStringLiteral("/myprojects") << base + QStringLiteral("/workshop")
                       << base;
        }
        candidates << dataHome + QStringLiteral("/wallpaperengine-kde/projects");

        for (const QString& candidate : candidates) {
            if (candidate.isEmpty()) continue;
            const QFileInfo info(candidate);
            if (info.isDir()) return info.canonicalFilePath();
        }
        return dataHome + QStringLiteral("/wallpaperengine-kde/projects");
    }

    // Build-time version string injected by CMake via WEK_VERSION.
    // CONSTANT: the value is fixed at compile time and never changes at
    // runtime; no NOTIFY signal is needed or emitted.
    QString version() const { return QStringLiteral(WEK_VERSION); }
};
} // namespace wekde
