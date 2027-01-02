#pragma once

#include <QProcess>
#include <QPointer>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStringList>
#include <QTemporaryDir>
#include <QTimer>
#include <QString>

namespace wekde
{

// Process-backed adapter for WallpaperEngineLover's linux-wallpaperengine.
// The Plasma wallpaper package remains the user's desktop plugin; the helper
// owns a Plasma wallpaper surface and is kept alive by this QML item.
class ExternalSceneEngine : public QQuickItem {
    Q_OBJECT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QString assets READ assets WRITE setAssets NOTIFY assetsChanged)
    Q_PROPERTY(int fps READ fps WRITE setFps)
    Q_PROPERTY(double speed READ speed WRITE setSpeed)
    Q_PROPERTY(double volume READ volume WRITE setVolume)
    Q_PROPERTY(bool muted READ muted WRITE setMuted)
    Q_PROPERTY(QString scaling READ scaling WRITE setScaling)
    Q_PROPERTY(QString userProperties READ userProperties WRITE setUserProperties)
    Q_PROPERTY(int msaaMode READ msaaMode WRITE setMsaaMode)
    Q_PROPERTY(double renderScale READ renderScale WRITE setRenderScale)
    Q_PROPERTY(bool hdrOutput READ hdrOutput WRITE setHdrOutput)
    Q_PROPERTY(QString postProcessing READ postProcessing WRITE setPostProcessing)
    Q_PROPERTY(bool mouseInput READ mouseInput WRITE setMouseInput)
    Q_PROPERTY(bool running READ isRunning NOTIFY runningChanged)

public:
    explicit ExternalSceneEngine(QQuickItem* parent = nullptr);
    ~ExternalSceneEngine() override;

    QString source() const { return m_source; }
    QString assets() const { return m_assets; }
    int fps() const { return m_fps; }
    double speed() const { return m_speed; }
    double volume() const { return m_volume; }
    bool muted() const { return m_muted; }
    QString scaling() const { return m_scaling; }
    QString userProperties() const { return m_userProperties; }
    int msaaMode() const { return m_msaaMode; }
    double renderScale() const { return m_renderScale; }
    bool hdrOutput() const { return m_hdrOutput; }
    QString postProcessing() const { return m_postProcessing; }
    bool mouseInput() const { return m_mouseInput; }
    bool isRunning() const { return m_process.state() != QProcess::NotRunning; }

    void setSource(const QString& value);
    void setAssets(const QString& value);
    void setFps(int value);
    void setSpeed(double value);
    void setVolume(double value);
    void setMuted(bool value);
    void setScaling(const QString& value);
    void setUserProperties(const QString& value);
    void setMsaaMode(int value);
    void setRenderScale(double value);
    void setHdrOutput(bool value);
    void setPostProcessing(const QString& value);
    void setMouseInput(bool value);

    Q_INVOKABLE void play();
    Q_INVOKABLE void pause();

signals:
    void sourceChanged();
    void assetsChanged();
    void runningChanged();
    void frameReady();
    void loadFailed(const QString& reason);

protected:
    void componentComplete() override;

private:
    void bindWindow(QQuickWindow* window);
    void scheduleStart(bool restart = false);
    void startIfReady();
    void startProcess();
    void stopProcess();
    void scheduleControlUpdate();
    void writeControlFile();
    QString screenName() const;
    QString projectDirectory() const;
    QString engineExecutable() const;
    QStringList arguments(const QString& controlFile) const;
    QString failureText(const QString& prefix) const;

    QProcess m_process;
    QTemporaryDir m_runtimeDir;
    QPointer<QQuickWindow> m_boundWindow;
    QTimer m_startTimer;
    QTimer m_readyTimer;
    QTimer m_controlTimer;
    QString m_source;
    QString m_assets;
    QString m_postProcessing;
    QString m_scaling { QStringLiteral("fit") };
    QString m_userProperties;
    QString m_lastEnginePath;
    QString m_lastScreenName;
    QString m_lastProjectDirectory;
    QByteArray m_stderrTail;
    int m_fps { 60 };
    int m_msaaMode { 0 };
    double m_speed { 1.0 };
    double m_volume { 1.0 };
    double m_renderScale { 1.0 };
    bool m_muted { false };
    bool m_hdrOutput { false };
    bool m_mouseInput { true };
    bool m_componentComplete { false };
    bool m_expectedStop { false };
    bool m_frameReported { false };
    bool m_paused { false };
};

} // namespace wekde
