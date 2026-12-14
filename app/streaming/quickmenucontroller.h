#pragma once

#include <QObject>
#include <QQuickView>
#include <QVariantList>
#include <QString>

#include "SDL_compat.h"

class Session;
class StreamingPreferences;
class OrcraftMediaBridge;

class QuickMenuController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool menuVisible READ menuVisible NOTIFY menuVisibleChanged)
    Q_PROPERTY(bool pillHovered READ pillHovered NOTIFY pillHoveredChanged)
    Q_PROPERTY(bool showQuickMenuIcon READ showQuickMenuIcon WRITE setShowQuickMenuIcon NOTIFY showQuickMenuIconChanged)
    Q_PROPERTY(bool isMacOS READ isMacOS CONSTANT)
    Q_PROPERTY(int topSafeInset READ topSafeInset NOTIFY stateChanged)
    Q_PROPERTY(bool isFullscreen READ isFullscreen NOTIFY stateChanged)
    Q_PROPERTY(bool isMouseLocked READ isMouseLocked NOTIFY stateChanged)
    Q_PROPERTY(int bitrateKbps READ bitrateKbps WRITE setBitrateKbps NOTIFY bitrateChanged)
    Q_PROPERTY(int liveBitrateKbps READ liveBitrateKbps NOTIFY bitrateChanged)
    Q_PROPERTY(bool adaptiveBitrate READ adaptiveBitrate WRITE setAdaptiveBitrate NOTIFY bitrateChanged)
    Q_PROPERTY(bool poorConnection READ poorConnection NOTIFY poorConnectionChanged)
    Q_PROPERTY(int windowsDisplayScale READ windowsDisplayScale WRITE setWindowsDisplayScale NOTIFY windowsDisplayScaleChanged)
    Q_PROPERTY(QString resolutionText READ resolutionText CONSTANT)
    Q_PROPERTY(int targetFps READ targetFps CONSTANT)
    Q_PROPERTY(int activeGamepads READ activeGamepads NOTIFY stateChanged)

    // Orcraft Clipboard, Mic, Camera & Controllers
    Q_PROPERTY(bool clipboardSync READ clipboardSync WRITE setClipboardSync NOTIFY mediaSettingsChanged)
    Q_PROPERTY(bool richPresence READ richPresence WRITE setRichPresence NOTIFY mediaSettingsChanged)
    Q_PROPERTY(bool micPassthrough READ micPassthrough WRITE setMicPassthrough NOTIFY mediaSettingsChanged)
    Q_PROPERTY(QString micDeviceId READ micDeviceId WRITE setMicDeviceId NOTIFY mediaSettingsChanged)
    Q_PROPERTY(QString micStatusText READ micStatusText NOTIFY mediaStatusChanged)
    Q_PROPERTY(bool camPassthrough READ camPassthrough WRITE setCamPassthrough NOTIFY mediaSettingsChanged)
    Q_PROPERTY(QString camDeviceId READ camDeviceId WRITE setCamDeviceId NOTIFY mediaSettingsChanged)
    Q_PROPERTY(QString camStatusText READ camStatusText NOTIFY mediaStatusChanged)
    Q_PROPERTY(bool swapFaceButtons READ swapFaceButtons WRITE setSwapFaceButtons NOTIFY controllerSettingsChanged)
    Q_PROPERTY(bool forceSingleController READ forceSingleController WRITE setForceSingleController NOTIFY controllerSettingsChanged)
    Q_PROPERTY(bool gamepadMouse READ gamepadMouse WRITE setGamepadMouse NOTIFY controllerSettingsChanged)
    Q_PROPERTY(bool backgroundGamepad READ backgroundGamepad WRITE setBackgroundGamepad NOTIFY controllerSettingsChanged)
    Q_PROPERTY(bool captureSysKeys READ captureSysKeys WRITE setCaptureSysKeys NOTIFY controllerSettingsChanged)

    // Live stats
    Q_PROPERTY(QString connectionStatus READ connectionStatus NOTIFY statsUpdated)
    Q_PROPERTY(QString connectionStatusColor READ connectionStatusColor NOTIFY statsUpdated)
    Q_PROPERTY(double currentFps READ currentFps NOTIFY statsUpdated)
    Q_PROPERTY(double currentBandwidthMbps READ currentBandwidthMbps NOTIFY statsUpdated)
    Q_PROPERTY(double currentLatencyMs READ currentLatencyMs NOTIFY statsUpdated)
    Q_PROPERTY(double currentPacketLoss READ currentPacketLoss NOTIFY statsUpdated)
    Q_PROPERTY(QVariantList fpsHistory READ fpsHistory NOTIFY statsUpdated)
    Q_PROPERTY(QVariantList bandwidthHistory READ bandwidthHistory NOTIFY statsUpdated)
    Q_PROPERTY(QVariantList latencyHistory READ latencyHistory NOTIFY statsUpdated)
    Q_PROPERTY(QVariantList packetLossHistory READ packetLossHistory NOTIFY statsUpdated)

public:
    explicit QuickMenuController(Session* session, SDL_Window* sdlWindow, StreamingPreferences* prefs, QObject* parent = nullptr);
    ~QuickMenuController();

    void initialize();
    void shutdown();
    static void hideRestartOverlay();
    void syncWindowGeometry();
    bool isPillHit(int localX, int localY) const;

    bool menuVisible() const { return m_MenuVisible; }
    bool pillHovered() const { return m_PillHovered; }
    void setPillHovered(bool hovered);
    bool showQuickMenuIcon() const;
    void setShowQuickMenuIcon(bool show);

    bool isMacOS() const;
    int topSafeInset() const;
    bool isFullscreen() const;
    bool isMouseLocked() const;
    int bitrateKbps() const;
    void setBitrateKbps(int kbps);
    int liveBitrateKbps() const;
    bool adaptiveBitrate() const;
    void setAdaptiveBitrate(bool enabled);
    bool poorConnection() const { return m_PoorConnection; }
    void setPoorConnection(bool poor);
    int windowsDisplayScale() const;
    void setWindowsDisplayScale(int scalePercent);
    QString resolutionText() const;
    int targetFps() const;
    int activeGamepads() const;

    bool clipboardSync() const;
    void setClipboardSync(bool enabled);
    bool richPresence() const;
    void setRichPresence(bool enabled);
    bool micPassthrough() const;
    void setMicPassthrough(bool enabled);
    QString micDeviceId() const;
    void setMicDeviceId(const QString& deviceId);
    QString micStatusText() const;
    bool camPassthrough() const;
    void setCamPassthrough(bool enabled);
    QString camDeviceId() const;
    void setCamDeviceId(const QString& deviceId);
    QString camStatusText() const;
    bool swapFaceButtons() const;
    void setSwapFaceButtons(bool enabled);
    bool forceSingleController() const;
    void setForceSingleController(bool enabled);
    bool gamepadMouse() const;
    void setGamepadMouse(bool enabled);
    bool backgroundGamepad() const;
    void setBackgroundGamepad(bool enabled);
    bool captureSysKeys() const;
    void setCaptureSysKeys(bool enabled);

    Q_INVOKABLE QVariantList availableAudioInputs() const;
    Q_INVOKABLE QVariantList availableVideoInputs() const;
    Q_INVOKABLE void sendWindowsShortcut(const QString& name);

    QString connectionStatus() const { return m_ConnectionStatus; }
    QString connectionStatusColor() const { return m_ConnectionStatusColor; }
    double currentFps() const { return m_CurrentFps; }
    double currentBandwidthMbps() const { return m_CurrentBandwidthMbps; }
    double currentLatencyMs() const { return m_CurrentLatencyMs; }
    double currentPacketLoss() const { return m_CurrentPacketLoss; }
    QVariantList fpsHistory() const { return m_FpsHistory; }
    QVariantList bandwidthHistory() const { return m_BandwidthHistory; }
    QVariantList latencyHistory() const { return m_LatencyHistory; }
    QVariantList packetLossHistory() const { return m_PacketLossHistory; }

    void updateStats(double fps, double bandwidthMbps, double latencyMs, double packetLossPercent);

    Q_INVOKABLE void toggleMenu();
    Q_INVOKABLE void closeMenu();
    Q_INVOKABLE void toggleFullscreen();
    Q_INVOKABLE void toggleMouseLock();
    Q_INVOKABLE void restartStream();
    Q_INVOKABLE void quitStream();
    Q_INVOKABLE void shutdownHost();

signals:
    void menuVisibleChanged();
    void pillHoveredChanged();
    void showQuickMenuIconChanged();
    void stateChanged();
    void windowsDisplayScaleChanged();
    void bitrateChanged();
    void poorConnectionChanged();
    void statsUpdated();
    void mediaSettingsChanged();
    void mediaStatusChanged();
    void controllerSettingsChanged();

private:
    void updateOverlayVisibility();
    void pushLiveBitrateToHost(int kbps);
    void scheduleLiveBitratePush(int kbps);

    Session* m_Session;
    SDL_Window* m_SdlWindow;
    StreamingPreferences* m_Preferences;

    QQuickView* m_PillView = nullptr;
    QQuickView* m_MenuView = nullptr;
    OrcraftMediaBridge* m_MediaBridge = nullptr;
    static QQuickView* s_RestartView;

    bool m_MenuVisible = false;
    bool m_PillHovered = false;
    bool m_WasCaptureActive = false;
    bool m_PoorConnection = false;
    int m_LiveBitrateKbps = 20000;
    int m_PendingLiveBitrateKbps = 0;
    int m_GoodNetworkTicks = 0;
    int m_AdaptiveCooldownTicks = 0;
    double m_BaselineLatencyMs = 0.0;
    class QTimer* m_BitrateDebounceTimer = nullptr;

    QString m_ConnectionStatus = QStringLiteral("Great");
    QString m_ConnectionStatusColor = QStringLiteral("#4ADE80");
    double m_CurrentFps = 0.0;
    double m_CurrentBandwidthMbps = 0.0;
    double m_CurrentLatencyMs = 0.0;
    double m_CurrentPacketLoss = 0.0;

    static constexpr int MAX_STATS_SAMPLES = 60;
    QVariantList m_FpsHistory;
    QVariantList m_BandwidthHistory;
    QVariantList m_LatencyHistory;
    QVariantList m_PacketLossHistory;
};
