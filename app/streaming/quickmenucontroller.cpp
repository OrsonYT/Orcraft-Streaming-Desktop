#include "quickmenucontroller.h"
#include "orcraftmediabridge.h"
#include "session.h"
#include "settings/streamingpreferences.h"
#include "backend/nvhttp.h"

#include <QQmlContext>
#include <QQuickItem>
#include <QColor>
#include <QTimer>
#include <QThreadPool>
#include <QGuiApplication>
#include <QScreen>
#include <QPixmap>
#include <QImage>
#include <QStandardPaths>
#include <QUrl>
#include <Limelight.h>

#ifdef Q_OS_DARWIN
extern int macTopSafeAreaInset(WId winId);
extern void macConfigureQuickMenuOverlayWindow(WId winId, bool fullscreenCover);
#endif

QQuickView* QuickMenuController::s_RestartView = nullptr;

QuickMenuController::QuickMenuController(Session* session, SDL_Window* sdlWindow, StreamingPreferences* prefs, QObject* parent)
    : QObject(parent),
      m_Session(session),
      m_SdlWindow(sdlWindow),
      m_Preferences(prefs)
{
    for (int i = 0; i < MAX_STATS_SAMPLES; i++) {
        m_FpsHistory.append(0.0);
        m_BandwidthHistory.append(0.0);
        m_LatencyHistory.append(0.0);
        m_PacketLossHistory.append(0.0);
    }
}

QuickMenuController::~QuickMenuController()
{
    shutdown();
}

void QuickMenuController::initialize()
{
    if (m_PillView != nullptr) {
        return;
    }

    auto setupOverlayView = [this](const QUrl& qmlUrl, bool acceptFocus) -> QQuickView* {
        QQuickView* view = new QQuickView();
        view->setColor(Qt::transparent);
        Qt::WindowFlags flags = Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool;
        if (!acceptFocus) {
            flags |= Qt::WindowDoesNotAcceptFocus;
        }
        view->setFlags(flags);
        view->setResizeMode(QQuickView::SizeRootObjectToView);
        view->rootContext()->setContextProperty(QStringLiteral("quickMenu"), this);
        view->setSource(qmlUrl);
        return view;
    };

    m_PillView = setupOverlayView(QUrl(QStringLiteral("qrc:/gui/QuickMenuPill.qml")), false);
    m_MenuView = setupOverlayView(QUrl(QStringLiteral("qrc:/gui/QuickMenuOverlay.qml")), true);

    if (m_Session != nullptr && m_Session->m_Computer != nullptr && m_MediaBridge == nullptr) {
        m_MediaBridge = new OrcraftMediaBridge(m_Session->m_Computer, m_Preferences, this);
        connect(m_MediaBridge, &OrcraftMediaBridge::statusChanged, this, &QuickMenuController::mediaStatusChanged);
        m_MediaBridge->start();
    }

    syncWindowGeometry();
    updateOverlayVisibility();

    if (s_RestartView != nullptr) {
        QTimer::singleShot(600, this, []() {
            QuickMenuController::hideRestartOverlay();
        });
    }
}

void QuickMenuController::hideRestartOverlay()
{
    if (s_RestartView != nullptr) {
        s_RestartView->hide();
        s_RestartView->deleteLater();
        s_RestartView = nullptr;
    }
}

void QuickMenuController::shutdown()
{
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->stop();
        m_MediaBridge->deleteLater();
        m_MediaBridge = nullptr;
    }
    if (m_MenuView != nullptr) {
        m_MenuView->hide();
        m_MenuView->deleteLater();
        m_MenuView = nullptr;
    }
    if (m_PillView != nullptr) {
        m_PillView->hide();
        m_PillView->deleteLater();
        m_PillView = nullptr;
    }
}

void QuickMenuController::syncWindowGeometry()
{
    if (m_SdlWindow == nullptr) {
        return;
    }

    int wx = 0, wy = 0, ww = 1280, wh = 720;
    SDL_GetWindowPosition(m_SdlWindow, &wx, &wy);
    SDL_GetWindowSize(m_SdlWindow, &ww, &wh);

    if (m_PillView != nullptr) {
        const int pillW = m_PoorConnection ? 264 : 44;
        const int pillH = 44;
        m_PillView->setGeometry(wx + (ww - pillW) / 2, wy + 10, pillW, pillH);
    }

    if (m_MenuView != nullptr) {
        QScreen* targetScreen = QGuiApplication::screenAt(QPoint(wx + ww / 2, wy + wh / 2));
        if (targetScreen == nullptr) {
            targetScreen = QGuiApplication::primaryScreen();
        }
        if (isFullscreen() && targetScreen != nullptr) {
            m_MenuView->setScreen(targetScreen);
            m_MenuView->setGeometry(targetScreen->geometry());
        } else {
            m_MenuView->setGeometry(wx, wy, ww, wh);
        }
#ifdef Q_OS_DARWIN
        if (m_MenuView->isVisible()) {
            macConfigureQuickMenuOverlayWindow(m_MenuView->winId(), isFullscreen());
        }
#endif
    }
}

void QuickMenuController::updateOverlayVisibility()
{
    if (m_MenuView != nullptr) {
        if (m_MenuVisible) {
            syncWindowGeometry();
            m_MenuView->show();
            syncWindowGeometry();
#ifdef Q_OS_DARWIN
            macConfigureQuickMenuOverlayWindow(m_MenuView->winId(), isFullscreen());
#endif
            m_MenuView->raise();
            m_MenuView->requestActivate();
        } else {
            m_MenuView->hide();
        }
    }

    if (m_PillView != nullptr) {
        if (!m_MenuVisible && (showQuickMenuIcon() || m_PoorConnection)) {
            syncWindowGeometry();
            m_PillView->show();
            m_PillView->raise();
        } else {
            m_PillView->hide();
        }
    }
}

bool QuickMenuController::showQuickMenuIcon() const
{
    return m_Preferences != nullptr ? m_Preferences->showQuickMenuIcon : true;
}

void QuickMenuController::setShowQuickMenuIcon(bool show)
{
    if (m_Preferences == nullptr || m_Preferences->showQuickMenuIcon == show) {
        return;
    }

    m_Preferences->showQuickMenuIcon = show;
    m_Preferences->save();
    emit showQuickMenuIconChanged();
    updateOverlayVisibility();
}

bool QuickMenuController::isMacOS() const
{
#ifdef Q_OS_DARWIN
    return true;
#else
    return false;
#endif
}

int QuickMenuController::topSafeInset() const
{
#ifdef Q_OS_DARWIN
    if (isFullscreen()) {
        int inset = macTopSafeAreaInset(m_MenuView ? m_MenuView->winId() : 0);
        return qMax(inset, 40);  // Always clear MacBook notch & menu bar in fullscreen
    }
#endif
    return 0;
}

bool QuickMenuController::isFullscreen() const
{
    if (m_SdlWindow == nullptr) {
        return false;
    }
    return (SDL_GetWindowFlags(m_SdlWindow) & SDL_WINDOW_FULLSCREEN_DESKTOP) != 0;
}

bool QuickMenuController::isPillHit(int localX, int localY) const
{
    if (m_MenuVisible || !showQuickMenuIcon() || m_SdlWindow == nullptr) {
        return false;
    }
    int ww = 0, wh = 0;
    SDL_GetWindowSize(m_SdlWindow, &ww, &wh);
    const int pillW = 64;
    const int pillH = 44;
    const int left = (ww - pillW) / 2;
    const int top = 6;
    return localX >= left && localX <= left + pillW && localY >= top && localY <= top + pillH;
}

void QuickMenuController::setPillHovered(bool hovered)
{
    if (m_PillHovered != hovered) {
        m_PillHovered = hovered;
        emit pillHoveredChanged();
    }
}

bool QuickMenuController::isMouseLocked() const
{
    if (m_Session == nullptr || m_Session->m_InputHandler == nullptr) {
        return false;
    }
    return m_Session->m_InputHandler->isMouseLocked();
}

int QuickMenuController::bitrateKbps() const
{
    return m_Preferences != nullptr ? m_Preferences->bitrateKbps : 20000;
}

int QuickMenuController::windowsDisplayScale() const
{
    return m_Preferences != nullptr ? m_Preferences->windowsDisplayScale : 0;
}

void QuickMenuController::setWindowsDisplayScale(int scalePercent)
{
    if (m_Preferences == nullptr) {
        return;
    }
    if (m_Preferences->windowsDisplayScale != scalePercent) {
        m_Preferences->windowsDisplayScale = scalePercent;
        m_Preferences->save();
        emit windowsDisplayScaleChanged();
    }
    if (m_Session != nullptr && m_Session->m_Computer != nullptr) {
        NvComputer* computer = m_Session->m_Computer;
        int w = m_Session->m_StreamConfig.width;
        int h = m_Session->m_StreamConfig.height;
        QThreadPool::globalInstance()->start([computer, w, h, scalePercent]() {
            NvHTTP http(computer);
            http.applyOrcraftDisplaySettings(w, h, scalePercent);
        });
    }
}

void QuickMenuController::setBitrateKbps(int kbps)
{
    if (m_Preferences == nullptr || m_Preferences->bitrateKbps == kbps) {
        return;
    }

    m_Preferences->bitrateKbps = kbps;
    m_Preferences->save();
    m_LiveBitrateKbps = kbps;
    emit bitrateChanged();

    // Apply live without restarting the stream (debounced 150ms for smooth slider dragging)
    scheduleLiveBitratePush(kbps);
}

int QuickMenuController::liveBitrateKbps() const
{
    if (m_LiveBitrateKbps > 0) {
        return m_LiveBitrateKbps;
    }
    return bitrateKbps();
}

bool QuickMenuController::adaptiveBitrate() const
{
    return m_Preferences != nullptr ? m_Preferences->adaptiveBitrate : false;
}

void QuickMenuController::setAdaptiveBitrate(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->adaptiveBitrate == enabled) {
        return;
    }
    m_Preferences->adaptiveBitrate = enabled;
    m_Preferences->save();
    m_GoodNetworkTicks = 0;
    m_AdaptiveCooldownTicks = 0;
    if (!enabled) {
        m_LiveBitrateKbps = m_Preferences->bitrateKbps;
        pushLiveBitrateToHost(m_LiveBitrateKbps);
    } else if (m_LiveBitrateKbps <= 0) {
        m_LiveBitrateKbps = m_Preferences->bitrateKbps;
    }
    emit bitrateChanged();
}

void QuickMenuController::setPoorConnection(bool poor)
{
    QMetaObject::invokeMethod(this, [this, poor]() {
        if (m_PoorConnection == poor) {
            return;
        }
        m_PoorConnection = poor;
        emit poorConnectionChanged();
        updateOverlayVisibility();
    }, Qt::QueuedConnection);
}

void QuickMenuController::scheduleLiveBitratePush(int kbps)
{
    m_PendingLiveBitrateKbps = kbps;
    if (m_BitrateDebounceTimer == nullptr) {
        m_BitrateDebounceTimer = new QTimer(this);
        m_BitrateDebounceTimer->setSingleShot(true);
        m_BitrateDebounceTimer->setInterval(150);
        connect(m_BitrateDebounceTimer, &QTimer::timeout, this, [this]() {
            if (m_PendingLiveBitrateKbps >= 500) {
                pushLiveBitrateToHost(m_PendingLiveBitrateKbps);
            }
        });
    }
    m_BitrateDebounceTimer->start();
}

void QuickMenuController::pushLiveBitrateToHost(int kbps)
{
    if (m_Session != nullptr && m_Session->m_Computer != nullptr && kbps >= 500) {
        NvComputer* computer = m_Session->m_Computer;
        QThreadPool::globalInstance()->start([computer, kbps]() {
            NvHTTP http(computer);
            http.applyOrcraftLiveBitrate(kbps);
        });
    }
}

QString QuickMenuController::resolutionText() const
{
    if (m_Preferences == nullptr) {
        return QStringLiteral("1920x1080");
    }
    return QStringLiteral("%1x%2").arg(m_Preferences->width).arg(m_Preferences->height);
}

int QuickMenuController::targetFps() const
{
    return m_Preferences != nullptr ? m_Preferences->fps : 60;
}

int QuickMenuController::activeGamepads() const
{
    return SDL_NumJoysticks();
}

void QuickMenuController::updateStats(double fps, double bandwidthMbps, double latencyMs, double packetLossPercent)
{
    m_CurrentFps = fps;
    m_CurrentBandwidthMbps = bandwidthMbps;
    m_CurrentLatencyMs = latencyMs;
    m_CurrentPacketLoss = packetLossPercent;

    if (packetLossPercent < 1.0 && latencyMs < 40.0) {
        m_ConnectionStatus = QStringLiteral("Great");
        m_ConnectionStatusColor = QStringLiteral("#4ADE80");
    } else if (packetLossPercent < 5.0 && latencyMs < 80.0) {
        m_ConnectionStatus = QStringLiteral("Good");
        m_ConnectionStatusColor = QStringLiteral("#FACC15");
    } else {
        m_ConnectionStatus = QStringLiteral("Poor");
        m_ConnectionStatusColor = QStringLiteral("#F87171");
    }

    auto pushSample = [](QVariantList& list, double value) {
        if (list.size() >= MAX_STATS_SAMPLES) {
            list.removeFirst();
        }
        list.append(value);
    };

    pushSample(m_FpsHistory, fps);
    pushSample(m_BandwidthHistory, bandwidthMbps);
    pushSample(m_LatencyHistory, latencyMs);
    pushSample(m_PacketLossHistory, packetLossPercent);

    // Update baseline latency & run Adaptive Bitrate controller when enabled
    if (latencyMs > 0.0) {
        if (m_BaselineLatencyMs <= 0.0) {
            m_BaselineLatencyMs = latencyMs;
        } else if (packetLossPercent < 0.5 && !m_PoorConnection) {
            m_BaselineLatencyMs = m_BaselineLatencyMs * 0.92 + latencyMs * 0.08;
        }
    }

    if (adaptiveBitrate() && m_Preferences != nullptr) {
        if (m_LiveBitrateKbps <= 0) {
            m_LiveBitrateKbps = m_Preferences->bitrateKbps;
        }
        if (m_AdaptiveCooldownTicks > 0) {
            m_AdaptiveCooldownTicks--;
        }

        const int targetKbps = m_Preferences->bitrateKbps;
        const int minKbps = qMax(2000, targetKbps / 5);
        const bool latencySpike = (m_BaselineLatencyMs > 0.0 && latencyMs > m_BaselineLatencyMs + 45.0 && packetLossPercent >= 0.5);
        const bool degraded = m_PoorConnection || packetLossPercent >= 2.0 || latencySpike;

        if (degraded) {
            m_GoodNetworkTicks = 0;
            if (m_AdaptiveCooldownTicks == 0 && m_LiveBitrateKbps > minKbps) {
                int nextKbps = qMax(minKbps, (int)(m_LiveBitrateKbps * 0.80 / 500) * 500);
                if (nextKbps != m_LiveBitrateKbps) {
                    m_LiveBitrateKbps = nextKbps;
                    m_AdaptiveCooldownTicks = 2;
                    pushLiveBitrateToHost(m_LiveBitrateKbps);
                    emit bitrateChanged();
                }
            }
        } else if (packetLossPercent < 0.3 && !m_PoorConnection) {
            m_GoodNetworkTicks++;
            if (m_GoodNetworkTicks >= 6 && m_AdaptiveCooldownTicks == 0 && m_LiveBitrateKbps < targetKbps) {
                int nextKbps = qMin(targetKbps, qMax(m_LiveBitrateKbps + 1000, (int)(m_LiveBitrateKbps * 1.12 / 500) * 500));
                if (nextKbps != m_LiveBitrateKbps) {
                    m_LiveBitrateKbps = nextKbps;
                    m_AdaptiveCooldownTicks = 3;
                    pushLiveBitrateToHost(m_LiveBitrateKbps);
                    emit bitrateChanged();
                }
            }
        }
    }

    emit statsUpdated();
}

void QuickMenuController::toggleMenu()
{
    m_MenuVisible = !m_MenuVisible;

    if (m_MenuVisible) {
        if (m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
            m_WasCaptureActive = m_Session->m_InputHandler->isCaptureActive();
            m_Session->m_InputHandler->setCaptureActive(false);
        }
        updateOverlayVisibility();
    } else {
        // Hide the overlay FIRST, then restore focus to the SDL window before re-capturing
        updateOverlayVisibility();
        if (m_SdlWindow != nullptr) {
            SDL_RaiseWindow(m_SdlWindow);
        }
        if (m_WasCaptureActive && m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
            m_Session->m_InputHandler->setCaptureActive(true);
            QTimer::singleShot(50, this, [this]() {
                if (!m_MenuVisible && m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
                    if (m_SdlWindow != nullptr) {
                        SDL_RaiseWindow(m_SdlWindow);
                    }
                    m_Session->m_InputHandler->setCaptureActive(true);
                }
            });
        }
    }

    emit menuVisibleChanged();
    emit stateChanged();
}

void QuickMenuController::closeMenu()
{
    if (m_MenuVisible) {
        toggleMenu();
    }
}

void QuickMenuController::toggleFullscreen()
{
    if (m_Session != nullptr) {
        closeMenu();
        m_Session->toggleFullscreen();
        emit stateChanged();
    }
}

void QuickMenuController::toggleMouseLock()
{
    if (m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
        bool nextLocked = !m_Session->m_InputHandler->isMouseLocked();
        m_Session->m_InputHandler->setMouseLockEnabled(nextLocked);
        if (m_Preferences != nullptr) {
            m_Preferences->mouseUnlocked = !nextLocked;
            m_Preferences->save();
        }
        // Keep capture active after closing menu so Windows stays controllable
        // (in unlocked mode, absolute free-cursor mode keeps the OS cursor visible & untrapped)
        m_WasCaptureActive = true;
        emit stateChanged();
    }
}

void QuickMenuController::restartStream()
{
    if (m_Session != nullptr) {
        m_MenuVisible = false;
        if (m_MenuView != nullptr) m_MenuView->hide();
        if (m_PillView != nullptr) m_PillView->hide();

        int wx = 0, wy = 0, ww = 1280, wh = 720;
        bool wasFull = isFullscreen();
        if (m_SdlWindow != nullptr) {
            SDL_GetWindowPosition(m_SdlWindow, &wx, &wy);
            SDL_GetWindowSize(m_SdlWindow, &ww, &wh);
        }

        // Wait 100ms so the OS composites a clean desktop frame without the Quick Menu
        QTimer::singleShot(100, this, [this, wx, wy, ww, wh, wasFull]() {
            if (m_Session == nullptr) {
                return;
            }

            QString imgPath = QStandardPaths::writableLocation(QStandardPaths::TempLocation) + QStringLiteral("/orcraft_restart_frame.png");
            QScreen* screen = QGuiApplication::primaryScreen();
            if (screen != nullptr) {
                QPixmap shot = screen->grabWindow(0, wx, wy, ww, wh);
                if (!shot.isNull()) {
                    QImage img = shot.toImage();
                    QImage small = img.scaled(qMax(1, img.width() / 16), qMax(1, img.height() / 16), Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
                    QImage blurred = small.scaled(img.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
                    blurred.save(imgPath, "PNG");
                }
            }

            hideRestartOverlay();
            s_RestartView = new QQuickView();
            s_RestartView->setColor(Qt::black);
            s_RestartView->setFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::Tool);
            s_RestartView->setResizeMode(QQuickView::SizeRootObjectToView);
            s_RestartView->setSource(QUrl(QStringLiteral("qrc:/gui/RestartOverlay.qml")));
            if (s_RestartView->rootObject() != nullptr) {
                s_RestartView->rootObject()->setProperty("frameSource", QUrl::fromLocalFile(imgPath).toString());
            }
            if (wasFull && screen != nullptr) {
                s_RestartView->setGeometry(screen->geometry());
            } else {
                s_RestartView->setGeometry(wx, wy, ww, wh);
            }
            s_RestartView->show();
            s_RestartView->raise();

            m_Session->requestRestart();
        });
    }
}

void QuickMenuController::quitStream()
{
    if (m_Session != nullptr) {
        closeMenu();
        SDL_Event event;
        event.type = SDL_QUIT;
        SDL_PushEvent(&event);
    }
}

void QuickMenuController::shutdownHost()
{
    // Send Windows Quick Link menu (Win + X), then U, then U to shut down Windows host
    closeMenu();
    LiSendKeyboardEvent(0x58, KEY_ACTION_DOWN, MODIFIER_META); // Win + X
    LiSendKeyboardEvent(0x58, KEY_ACTION_UP, MODIFIER_META);
    QTimer::singleShot(350, this, []() {
        LiSendKeyboardEvent(0x55, KEY_ACTION_DOWN, 0); // U
        LiSendKeyboardEvent(0x55, KEY_ACTION_UP, 0);
    });
    QTimer::singleShot(650, this, []() {
        LiSendKeyboardEvent(0x55, KEY_ACTION_DOWN, 0); // U
        LiSendKeyboardEvent(0x55, KEY_ACTION_UP, 0);
    });
}

bool QuickMenuController::clipboardSync() const
{
    return m_Preferences != nullptr ? m_Preferences->clipboardSync : true;
}

void QuickMenuController::setClipboardSync(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->clipboardSync == enabled) {
        return;
    }
    m_Preferences->clipboardSync = enabled;
    m_Preferences->save();
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->setClipboardSyncEnabled(enabled);
    }
    emit mediaSettingsChanged();
}

bool QuickMenuController::richPresence() const
{
    return m_Preferences != nullptr ? m_Preferences->richPresence : true;
}

void QuickMenuController::setRichPresence(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->richPresence == enabled) {
        return;
    }
    m_Preferences->richPresence = enabled;
    m_Preferences->save();
    emit mediaSettingsChanged();
}

bool QuickMenuController::micPassthrough() const
{
    return m_Preferences != nullptr ? m_Preferences->micPassthrough : false;
}

void QuickMenuController::setMicPassthrough(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->micPassthrough == enabled) {
        return;
    }
    m_Preferences->micPassthrough = enabled;
    m_Preferences->save();
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->setMicEnabled(enabled);
    }
    emit mediaSettingsChanged();
}

QString QuickMenuController::micDeviceId() const
{
    return m_Preferences != nullptr ? m_Preferences->micDeviceId : QString();
}

void QuickMenuController::setMicDeviceId(const QString& deviceId)
{
    if (m_Preferences == nullptr || m_Preferences->micDeviceId == deviceId) {
        return;
    }
    m_Preferences->micDeviceId = deviceId;
    m_Preferences->save();
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->setMicDeviceId(deviceId);
    }
    emit mediaSettingsChanged();
}

QString QuickMenuController::micStatusText() const
{
    return m_MediaBridge != nullptr ? m_MediaBridge->micStatusText() : QStringLiteral("Inactif");
}

bool QuickMenuController::camPassthrough() const
{
    return m_Preferences != nullptr ? m_Preferences->camPassthrough : false;
}

void QuickMenuController::setCamPassthrough(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->camPassthrough == enabled) {
        return;
    }
    m_Preferences->camPassthrough = enabled;
    m_Preferences->save();
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->setCamEnabled(enabled);
    }
    emit mediaSettingsChanged();
}

QString QuickMenuController::camDeviceId() const
{
    return m_Preferences != nullptr ? m_Preferences->camDeviceId : QString();
}

void QuickMenuController::setCamDeviceId(const QString& deviceId)
{
    if (m_Preferences == nullptr || m_Preferences->camDeviceId == deviceId) {
        return;
    }
    m_Preferences->camDeviceId = deviceId;
    m_Preferences->save();
    if (m_MediaBridge != nullptr) {
        m_MediaBridge->setCamDeviceId(deviceId);
    }
    emit mediaSettingsChanged();
}

QString QuickMenuController::camStatusText() const
{
    return m_MediaBridge != nullptr ? m_MediaBridge->camStatusText() : QStringLiteral("Inactif");
}

bool QuickMenuController::swapFaceButtons() const
{
    return m_Preferences != nullptr ? m_Preferences->swapFaceButtons : false;
}

void QuickMenuController::setSwapFaceButtons(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->swapFaceButtons == enabled) {
        return;
    }
    m_Preferences->swapFaceButtons = enabled;
    m_Preferences->save();
    if (m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
        m_Session->m_InputHandler->setSwapFaceButtons(enabled);
    }
    emit controllerSettingsChanged();
}

bool QuickMenuController::forceSingleController() const
{
    return m_Preferences != nullptr ? !m_Preferences->multiController : false;
}

void QuickMenuController::setForceSingleController(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->multiController == !enabled) {
        return;
    }
    m_Preferences->multiController = !enabled;
    m_Preferences->save();
    emit controllerSettingsChanged();
}

bool QuickMenuController::gamepadMouse() const
{
    return m_Preferences != nullptr ? m_Preferences->gamepadMouse : true;
}

void QuickMenuController::setGamepadMouse(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->gamepadMouse == enabled) {
        return;
    }
    m_Preferences->gamepadMouse = enabled;
    m_Preferences->save();
    if (m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
        m_Session->m_InputHandler->setGamepadMouse(enabled);
    }
    emit controllerSettingsChanged();
}

bool QuickMenuController::backgroundGamepad() const
{
    return m_Preferences != nullptr ? m_Preferences->backgroundGamepad : false;
}

void QuickMenuController::setBackgroundGamepad(bool enabled)
{
    if (m_Preferences == nullptr || m_Preferences->backgroundGamepad == enabled) {
        return;
    }
    m_Preferences->backgroundGamepad = enabled;
    m_Preferences->save();
    SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, enabled ? "1" : "0");
    emit controllerSettingsChanged();
}

bool QuickMenuController::captureSysKeys() const
{
    return m_Preferences != nullptr ? (m_Preferences->captureSysKeysMode != StreamingPreferences::CSK_OFF) : false;
}

void QuickMenuController::setCaptureSysKeys(bool enabled)
{
    if (m_Preferences == nullptr) {
        return;
    }
    auto nextMode = enabled ? StreamingPreferences::CSK_ALWAYS : StreamingPreferences::CSK_OFF;
    if (m_Preferences->captureSysKeysMode == nextMode) {
        return;
    }
    m_Preferences->captureSysKeysMode = nextMode;
    m_Preferences->save();
    if (m_Session != nullptr && m_Session->m_InputHandler != nullptr) {
        m_Session->m_InputHandler->setCaptureSystemKeysMode(nextMode);
    }
    emit controllerSettingsChanged();
}

QVariantList QuickMenuController::availableAudioInputs() const
{
    return m_Preferences != nullptr ? m_Preferences->availableAudioInputs() : QVariantList();
}

QVariantList QuickMenuController::availableVideoInputs() const
{
    return m_Preferences != nullptr ? m_Preferences->availableVideoInputs() : QVariantList();
}

void QuickMenuController::sendWindowsShortcut(const QString& name)
{
    closeMenu();
    auto sendCombo = [](short vk, char mods) {
        LiSendKeyboardEvent(vk, KEY_ACTION_DOWN, mods);
        LiSendKeyboardEvent(vk, KEY_ACTION_UP, mods);
    };

    if (name == QStringLiteral("ctrl_alt_del")) {
        sendCombo(0x2E, MODIFIER_CTRL | MODIFIER_ALT);  // VK_DELETE
    } else if (name == QStringLiteral("win_tab")) {
        sendCombo(0x09, MODIFIER_META);  // VK_TAB
    } else if (name == QStringLiteral("alt_tab")) {
        sendCombo(0x09, MODIFIER_ALT);
    } else if (name == QStringLiteral("win_d")) {
        sendCombo(0x44, MODIFIER_META);  // D
    } else if (name == QStringLiteral("win_l")) {
        sendCombo(0x4C, MODIFIER_META);  // L
    } else if (name == QStringLiteral("alt_f4")) {
        sendCombo(0x73, MODIFIER_ALT);  // VK_F4
    } else if (name == QStringLiteral("task_manager")) {
        sendCombo(0x1B, MODIFIER_CTRL | MODIFIER_SHIFT);  // VK_ESCAPE
    }
}
