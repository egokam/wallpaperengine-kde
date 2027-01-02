#include "ExternalSceneEngine.hpp"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonValue>
#include <QProcessEnvironment>
#include <QQuickWindow>
#include <QSaveFile>
#include <QScreen>
#include <QStandardPaths>
#include <QUrl>
#include <QtGlobal>

#include <algorithm>
#include <csignal>
#include <unistd.h>

namespace wekde
{

namespace
{

QString jsonValueForArgument(const QJsonValue& value) {
    if (value.isString()) return value.toString();
    if (value.isBool()) return value.toBool() ? QStringLiteral("true") : QStringLiteral("false");
    if (value.isDouble()) return QString::number(value.toDouble(), 'g', 15);
    if (value.isNull()) return QStringLiteral("null");
    if (value.isArray())
        return QString::fromUtf8(QJsonDocument(value.toArray()).toJson(QJsonDocument::Compact));
    if (value.isObject())
        return QString::fromUtf8(QJsonDocument(value.toObject()).toJson(QJsonDocument::Compact));
    return {};
}

QString resolvedPath(const QString& value) {
    const QUrl url(value);
    if (url.isLocalFile()) return url.toLocalFile();
    return value;
}

} // namespace

ExternalSceneEngine::ExternalSceneEngine(QQuickItem* parent)
    : QQuickItem(parent),
      m_runtimeDir(QDir::tempPath() + QStringLiteral("/wek-scene-XXXXXX")) {
    setFlag(ItemHasContents, false);
    if (!m_runtimeDir.isValid()) {
        qWarning() << "[WEK] Could not create a private runtime folder for the scene engine";
    }

    m_startTimer.setSingleShot(true);
    m_startTimer.setInterval(50);
    connect(&m_startTimer, &QTimer::timeout, this, &ExternalSceneEngine::startIfReady);

    m_readyTimer.setSingleShot(true);
    m_readyTimer.setInterval(1200);
    connect(&m_readyTimer, &QTimer::timeout, this, [this] {
        if (isRunning() && !m_frameReported) {
            m_frameReported = true;
            emit frameReady();
        }
    });

    m_controlTimer.setSingleShot(true);
    m_controlTimer.setInterval(35);
    connect(&m_controlTimer, &QTimer::timeout, this, &ExternalSceneEngine::writeControlFile);

    connect(this, &QQuickItem::windowChanged, this, &ExternalSceneEngine::bindWindow);
    connect(&m_process, &QProcess::started, this, [this] {
        emit runningChanged();
        m_readyTimer.start();
        scheduleControlUpdate();
    });
    connect(&m_process, &QProcess::readyReadStandardError, this, [this] {
        m_stderrTail.append(m_process.readAllStandardError());
        constexpr qsizetype kTailLimit = 8192;
        if (m_stderrTail.size() > kTailLimit)
            m_stderrTail.remove(0, m_stderrTail.size() - kTailLimit);
    });
    connect(&m_process, &QProcess::finished, this, [this](int exitCode, QProcess::ExitStatus status) {
        m_readyTimer.stop();
        emit runningChanged();
        if (m_expectedStop || m_source.isEmpty()) return;
        const QString reason = failureText(
            QStringLiteral("linux-wallpaperengine stopped unexpectedly (exit code %1, status %2)")
                .arg(exitCode)
                .arg(status == QProcess::NormalExit ? QStringLiteral("normal")
                                                    : QStringLiteral("crash")));
        emit loadFailed(reason);
    });
    connect(&m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (m_expectedStop || error != QProcess::FailedToStart) return;
        emit runningChanged();
        emit loadFailed(failureText(QStringLiteral("Could not start linux-wallpaperengine")));
    });
}

ExternalSceneEngine::~ExternalSceneEngine() { stopProcess(); }

void ExternalSceneEngine::componentComplete() {
    QQuickItem::componentComplete();
    m_componentComplete = true;
    bindWindow(window());
    scheduleStart();
}

void ExternalSceneEngine::bindWindow(QQuickWindow* quickWindow) {
    if (m_boundWindow == quickWindow) {
        scheduleStart(true);
        return;
    }
    m_boundWindow = quickWindow;
    if (quickWindow != nullptr) {
        connect(quickWindow, &QWindow::screenChanged, this, [this](QScreen*) {
            scheduleStart(true);
        });
    }
    scheduleStart(true);
}

void ExternalSceneEngine::setSource(const QString& value) {
    const QString normalized = resolvedPath(value);
    if (m_source == normalized) return;
    m_source = normalized;
    emit sourceChanged();
    scheduleStart(true);
}

void ExternalSceneEngine::setAssets(const QString& value) {
    const QString normalized = resolvedPath(value);
    if (m_assets == normalized) return;
    m_assets = normalized;
    emit assetsChanged();
    scheduleStart(true);
}

void ExternalSceneEngine::setFps(int value) {
    value = std::clamp(value, 1, 240);
    if (m_fps == value) return;
    m_fps = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setSpeed(double value) {
    value = std::clamp(value, 0.01, 10.0);
    if (qFuzzyCompare(m_speed, value)) return;
    m_speed = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setVolume(double value) {
    value = std::clamp(value, 0.0, 1.0);
    if (qFuzzyCompare(m_volume + 1.0, value + 1.0)) return;
    m_volume = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setMuted(bool value) {
    if (m_muted == value) return;
    m_muted = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setScaling(const QString& value) {
    if (m_scaling == value) return;
    m_scaling = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setUserProperties(const QString& value) {
    if (m_userProperties == value) return;
    m_userProperties = value;
    scheduleControlUpdate();
}

void ExternalSceneEngine::setMsaaMode(int value) {
    if (m_msaaMode == value) return;
    m_msaaMode = value;
    scheduleStart(true);
}

void ExternalSceneEngine::setRenderScale(double value) {
    value = std::clamp(value, 0.1, 1.0);
    if (qFuzzyCompare(m_renderScale, value)) return;
    m_renderScale = value;
    scheduleStart(true);
}

void ExternalSceneEngine::setHdrOutput(bool value) {
    if (m_hdrOutput == value) return;
    m_hdrOutput = value;
    scheduleStart(true);
}

void ExternalSceneEngine::setPostProcessing(const QString& value) {
    if (m_postProcessing == value) return;
    m_postProcessing = value;
    scheduleStart(true);
}

void ExternalSceneEngine::setMouseInput(bool value) {
    if (m_mouseInput == value) return;
    m_mouseInput = value;
    scheduleStart(true);
}

void ExternalSceneEngine::play() {
    if (!m_paused) return;
    m_paused = false;
    scheduleControlUpdate();
}

void ExternalSceneEngine::pause() {
    if (m_paused) return;
    m_paused = true;
    scheduleControlUpdate();
}

void ExternalSceneEngine::scheduleStart(bool restart) {
    if (!m_componentComplete) return;
    if (restart && isRunning()) {
        stopProcess();
    }
    if (!m_source.isEmpty() && window() != nullptr && !m_startTimer.isActive())
        m_startTimer.start();
}

void ExternalSceneEngine::startIfReady() {
    if (!m_componentComplete || m_source.isEmpty() || window() == nullptr) return;
    const QString screen = screenName();
    const QString project = projectDirectory();
    const QString executable = engineExecutable();
    if (screen.isEmpty()) {
        emit loadFailed(QStringLiteral("Plasma did not provide a screen name for this wallpaper."));
        return;
    }
    if (project.isEmpty() || !QFileInfo::exists(QDir(project).filePath(QStringLiteral("project.json")))) {
        emit loadFailed(QStringLiteral("The selected scene folder does not contain project.json."));
        return;
    }
    if (executable.isEmpty()) {
        emit loadFailed(QStringLiteral(
            "linux-wallpaperengine was not found. Re-run install.sh or install WE Manager's engine."));
        return;
    }

    if (isRunning() && m_lastScreenName == screen && m_lastProjectDirectory == project &&
        m_lastEnginePath == executable)
        return;
    if (isRunning()) stopProcess();
    startProcess();
}

void ExternalSceneEngine::startProcess() {
    if (!m_runtimeDir.isValid()) {
        emit loadFailed(QStringLiteral("Could not create a private runtime folder for linux-wallpaperengine."));
        return;
    }
    const QString screen = screenName();
    const QString project = projectDirectory();
    const QString executable = engineExecutable();
    if (screen.isEmpty() || project.isEmpty() || executable.isEmpty()) return;

    const QString controlFile = QDir(m_runtimeDir.path()).filePath(QStringLiteral("control.txt"));
    m_lastScreenName = screen;
    m_lastProjectDirectory = project;
    m_lastEnginePath = executable;
    m_stderrTail.clear();
    m_frameReported = false;
    m_expectedStop = false;

    const QStringList args = arguments(controlFile);
    qInfo().noquote() << "[WEK] starting linux-wallpaperengine for" << screen << "using" << project;
    m_process.setProgram(executable);
    m_process.setArguments(args);
    m_process.setProcessChannelMode(QProcess::SeparateChannels);
    m_process.start();
}

void ExternalSceneEngine::stopProcess() {
    m_startTimer.stop();
    m_readyTimer.stop();
    m_controlTimer.stop();
    if (m_process.state() == QProcess::NotRunning) return;
    m_expectedStop = true;
    m_process.terminate();
    if (!m_process.waitForFinished(300)) {
        m_process.kill();
        m_process.waitForFinished(700);
    }
    m_expectedStop = false;
}

void ExternalSceneEngine::scheduleControlUpdate() {
    if (isRunning() && !m_controlTimer.isActive()) m_controlTimer.start();
}

void ExternalSceneEngine::writeControlFile() {
    if (!isRunning()) return;
    const QString path = QDir(m_runtimeDir.path()).filePath(QStringLiteral("control.txt"));
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        qWarning() << "[WEK] Could not write the scene engine control file:" << path;
        return;
    }

    QStringList lines {
        QStringLiteral("fps=%1").arg(m_fps),
        QStringLiteral("speed=%1").arg(m_speed, 0, 'g', 8),
        QStringLiteral("volume=%1").arg(m_muted ? 0 : qRound(m_volume * 100.0)),
        QStringLiteral("mute=%1").arg(m_muted ? QStringLiteral("on") : QStringLiteral("off")),
        QStringLiteral("pause=%1").arg(m_paused ? QStringLiteral("on") : QStringLiteral("off")),
        QStringLiteral("scaling=%1").arg(m_scaling),
    };
    const QJsonDocument properties = QJsonDocument::fromJson(m_userProperties.toUtf8());
    if (properties.isObject()) {
        const QJsonObject object = properties.object();
        for (auto it = object.constBegin(); it != object.constEnd(); ++it)
            lines << QStringLiteral("property=%1=%2").arg(it.key(), jsonValueForArgument(it.value()));
    }
    const QByteArray data = (lines.join(QLatin1Char('\n')) + QLatin1Char('\n')).toUtf8();
    if (file.write(data) != data.size() || !file.commit()) {
        qWarning() << "[WEK] Could not commit the scene engine control file:" << path;
        return;
    }
    const qint64 pid = m_process.processId();
    if (pid > 0 && ::kill(static_cast<pid_t>(pid), SIGUSR1) != 0)
        qWarning() << "[WEK] Could not signal linux-wallpaperengine to read updated settings";
}

QString ExternalSceneEngine::screenName() const {
    QQuickWindow* quickWindow = window();
    return quickWindow && quickWindow->screen() ? quickWindow->screen()->name() : QString();
}

QString ExternalSceneEngine::projectDirectory() const {
    if (m_source.isEmpty()) return {};
    const QFileInfo info(m_source);
    if (info.isDir()) return info.canonicalFilePath();
    return info.absolutePath();
}

QString ExternalSceneEngine::engineExecutable() const {
    const QString dataHome = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation);
    const QStringList candidates {
        QDir(dataHome).filePath(QStringLiteral("wallpaperengine-kde/engine-v" WEK_SCENE_ENGINE_VERSION "/linux-wallpaperengine")),
        QDir(dataHome).filePath(QStringLiteral("linux-wallpaperengine-kde/linux-wallpaperengine")),
        QDir(QDir::homePath()).filePath(QStringLiteral(".local/bin/linux-wallpaperengine")),
        QStandardPaths::findExecutable(QStringLiteral("linux-wallpaperengine")),
    };
    for (const QString& candidate : candidates) {
        if (candidate.isEmpty()) continue;
        const QFileInfo info(candidate);
        if (info.isFile() && info.isExecutable()) return info.canonicalFilePath();
    }
    return {};
}

QStringList ExternalSceneEngine::arguments(const QString& controlFile) const {
    QStringList args {
        QStringLiteral("--screen-root"), screenName(),
        QStringLiteral("--bg"), projectDirectory(),
        QStringLiteral("--control-file"), controlFile,
        QStringLiteral("--fps"), QString::number(m_fps),
        QStringLiteral("--speed"), QString::number(m_speed, 'g', 8),
        QStringLiteral("--volume"), QString::number(m_muted ? 0 : qRound(m_volume * 100.0)),
        QStringLiteral("--scaling"), m_scaling,
    };
    const QFileInfo assetsInfo(m_assets);
    if (!m_assets.isEmpty() && assetsInfo.isDir() &&
        QDir(assetsInfo.canonicalFilePath()).exists(QStringLiteral("materials"))) {
        args << QStringLiteral("--assets-dir") << assetsInfo.canonicalFilePath();
    }
    if (m_hdrOutput) args << QStringLiteral("--hdr");
    if (!m_mouseInput) args << QStringLiteral("--disable-mouse");
    if (m_renderScale < 0.999) {
        args << QStringLiteral("--render-scale") << QString::number(m_renderScale, 'g', 8);
    }
    if (m_msaaMode == 1) args << QStringLiteral("--msaa") << QStringLiteral("none");
    else if (m_msaaMode == 2) args << QStringLiteral("--msaa") << QStringLiteral("x2");
    else if (m_msaaMode == 4) args << QStringLiteral("--msaa") << QStringLiteral("x4");
    if (!m_postProcessing.isEmpty())
        args << QStringLiteral("--post-processing") << m_postProcessing;

    const QJsonDocument properties = QJsonDocument::fromJson(m_userProperties.toUtf8());
    if (properties.isObject()) {
        const QJsonObject object = properties.object();
        for (auto it = object.constBegin(); it != object.constEnd(); ++it) {
            args << QStringLiteral("--set-property")
                 << QStringLiteral("%1=%2").arg(it.key(), jsonValueForArgument(it.value()));
        }
    }
    return args;
}

QString ExternalSceneEngine::failureText(const QString& prefix) const {
    const QString details = QString::fromLocal8Bit(m_stderrTail).trimmed();
    return details.isEmpty() ? prefix : prefix + QStringLiteral(":\n") + details;
}

} // namespace wekde
