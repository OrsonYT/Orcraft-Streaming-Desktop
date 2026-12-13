#include "orcraftmediabridge.h"
#include "backend/nvcomputer.h"
#include "backend/nvhttp.h"
#include "settings/streamingpreferences.h"

#include <QGuiApplication>
#include <QClipboard>
#include <QMediaDevices>
#include <QAudioDevice>
#include <QCameraDevice>
#include <QAudioFormat>
#include <QThreadPool>
#include <QMetaObject>
#include <QBuffer>
#include <QImage>
#include <QHostInfo>
#include <cstring>
#include <functional>

#ifdef Q_OS_DARWIN
extern void macRequestCameraPermission(std::function<void(bool)> callback);
extern void macRequestMicrophonePermission(std::function<void(bool)> callback);
extern bool macStartCameraCapture(const std::string& preferredNameOrId, std::function<void(const uint8_t*, size_t)> onJpegFrame);
extern void macStopCameraCapture();
#endif

OrcraftMediaBridge::OrcraftMediaBridge(NvComputer* computer, StreamingPreferences* prefs, QObject* parent)
    : QObject(parent),
      m_Computer(computer),
      m_Preferences(prefs)
{
    m_ClipboardTimer = new QTimer(this);
    m_ClipboardTimer->setInterval(1200);
    connect(m_ClipboardTimer, &QTimer::timeout, this, &OrcraftMediaBridge::pollRemoteClipboard);

    if (QClipboard* cb = QGuiApplication::clipboard()) {
        connect(cb, &QClipboard::dataChanged, this, &OrcraftMediaBridge::onLocalClipboardChanged);
    }
}

OrcraftMediaBridge::~OrcraftMediaBridge()
{
    stop();
}

QString OrcraftMediaBridge::resolveHostAddress() const
{
    if (m_Computer == nullptr) {
        return QString();
    }
    return m_Computer->activeAddress.address();
}

void OrcraftMediaBridge::start()
{
    if (m_Started) {
        return;
    }
    m_Started = true;

    if (QClipboard* cb = QGuiApplication::clipboard()) {
        m_LastSyncedClipboard = cb->text();
    }

    if (m_Preferences != nullptr && m_Preferences->clipboardSync) {
        m_ClipboardTimer->start();
    }
    if (m_Preferences != nullptr && m_Preferences->micPassthrough) {
        startMicInternal();
    }
    if (m_Preferences != nullptr && m_Preferences->camPassthrough) {
        startCamInternal();
    }
}

void OrcraftMediaBridge::stop()
{
    if (!m_Started) {
        return;
    }
    m_Started = false;
    m_ClipboardTimer->stop();
    stopMicInternal(true);
    stopCamInternal(true);
}

void OrcraftMediaBridge::setClipboardSyncEnabled(bool enabled)
{
    if (!m_Started) {
        return;
    }
    if (enabled) {
        if (!m_ClipboardTimer->isActive()) {
            m_ClipboardTimer->start();
        }
    } else {
        m_ClipboardTimer->stop();
    }
}

void OrcraftMediaBridge::onLocalClipboardChanged()
{
    if (!m_Started || m_SuppressLocalClipboard || m_Preferences == nullptr || !m_Preferences->clipboardSync || m_Computer == nullptr) {
        return;
    }
    QClipboard* cb = QGuiApplication::clipboard();
    if (!cb) {
        return;
    }
    QString text = cb->text();
    if (text.isEmpty() || text == m_LastSyncedClipboard || text.size() > 256 * 1024) {
        return;
    }
    m_LastSyncedClipboard = text;
    NvComputer* computer = m_Computer;
    QThreadPool::globalInstance()->start([computer, text]() {
        NvHTTP http(computer);
        http.setOrcraftClipboard(text);
    });
}

void OrcraftMediaBridge::pollRemoteClipboard()
{
    if (!m_Started || m_Preferences == nullptr || !m_Preferences->clipboardSync || m_Computer == nullptr) {
        return;
    }
    if (m_ClipboardPollInFlight.exchange(true)) {
        return;
    }

    NvComputer* computer = m_Computer;
    QPointer<OrcraftMediaBridge> self(this);
    QThreadPool::globalInstance()->start([self, computer]() {
        bool ok = false;
        NvHTTP http(computer);
        QString remoteText = http.getOrcraftClipboard(&ok);
        if (!self) {
            return;
        }
        QMetaObject::invokeMethod(self, [self, ok, remoteText]() {
            if (!self) {
                return;
            }
            self->m_ClipboardPollInFlight.store(false);
            if (!ok || !self->m_Started || remoteText.isEmpty() || remoteText == self->m_LastSyncedClipboard) {
                return;
            }
            self->m_LastSyncedClipboard = remoteText;
            if (QClipboard* cb = QGuiApplication::clipboard()) {
                self->m_SuppressLocalClipboard = true;
                cb->setText(remoteText);
                self->m_SuppressLocalClipboard = false;
            }
        }, Qt::QueuedConnection);
    });
}

void OrcraftMediaBridge::setMicEnabled(bool enabled)
{
    if (!m_Started) {
        return;
    }
    if (enabled) {
        startMicInternal();
    } else {
        stopMicInternal(true);
    }
}

void OrcraftMediaBridge::setMicDeviceId(const QString& deviceId)
{
    Q_UNUSED(deviceId);
    if (m_Started && m_Preferences != nullptr && m_Preferences->micPassthrough) {
        stopMicInternal(false);
        startMicInternal();
    }
}

void OrcraftMediaBridge::startMicInternal()
{
    stopMicInternal(false);
    if (m_Computer == nullptr) {
        return;
    }

    m_MicStatusText = QStringLiteral("Initialisation du micro virtuel...");
    emit statusChanged();

    NvComputer* computer = m_Computer;
    QString hostStr = resolveHostAddress();
    QPointer<OrcraftMediaBridge> self(this);

    QThreadPool::globalInstance()->start([self, computer, hostStr]() {
        quint16 port = 0;
        quint32 token = 0;
        QString status;
        NvHTTP http(computer);
        bool ok = http.controlOrcraftMic(true, port, token, status);

        QHostAddress addr(hostStr);
        if (addr.isNull()) {
            QHostInfo info = QHostInfo::fromName(hostStr);
            if (!info.addresses().isEmpty()) {
                addr = info.addresses().first();
            }
        }

        if (!self) {
            return;
        }
        QMetaObject::invokeMethod(self, [self, ok, port, token, status, addr]() {
            if (!self || !self->m_Started || !self->m_Preferences || !self->m_Preferences->micPassthrough) {
                return;
            }
            if (!ok || addr.isNull()) {
                if (status == QStringLiteral("vbcable_missing")) {
                    self->m_MicStatusText = QStringLiteral("VB-Cable non installé sur le PC hôte");
                } else {
                    self->m_MicStatusText = QStringLiteral("Impossible de démarrer le micro virtuel");
                }
                emit self->statusChanged();
                return;
            }

            QAudioDevice selected = QMediaDevices::defaultAudioInput();
            QByteArray wantedId = QByteArray::fromBase64(self->m_Preferences->micDeviceId.toUtf8());
            if (!wantedId.isEmpty()) {
                for (const QAudioDevice& dev : QMediaDevices::audioInputs()) {
                    if (dev.id() == wantedId) {
                        selected = dev;
                        break;
                    }
                }
            }
            if (selected.isNull()) {
                self->m_MicStatusText = QStringLiteral("Aucun microphone détecté sur cet appareil");
                emit self->statusChanged();
                return;
            }

            QAudioFormat fmt;
            fmt.setSampleRate(48000);
            fmt.setChannelCount(1);
            fmt.setSampleFormat(QAudioFormat::Int16);
            if (!selected.isFormatSupported(fmt)) {
                fmt = selected.preferredFormat();
                fmt.setSampleFormat(QAudioFormat::Int16);
                if (!selected.isFormatSupported(fmt)) {
                    fmt = selected.preferredFormat();
                }
            }

            self->m_MicSampleRate = fmt.sampleRate();
            self->m_MicChannels = qBound(1, fmt.channelCount(), 2);
            self->m_HostAddr = addr;
            self->m_MicPort = port;
            self->m_MicToken = token;
            self->m_MicSeq = 0;
            self->m_MicPcmAccum.clear();

            self->m_MicUdp = new QUdpSocket(self);
            self->m_AudioSource = new QAudioSource(selected, fmt, self);
            self->m_AudioSource->setBufferSize(self->m_MicSampleRate * self->m_MicChannels * 2 / 25);  // ~40ms
            self->m_AudioIO = self->m_AudioSource->start();
            if (self->m_AudioIO != nullptr) {
                connect(self->m_AudioIO, &QIODevice::readyRead, self, &OrcraftMediaBridge::onMicReadyRead);
                self->m_MicStatusText = QStringLiteral("Actif → Orcraft Streaming Microphone");
            } else {
                self->m_MicStatusText = QStringLiteral("Accès microphone refusé ou indisponible");
            }
            emit self->statusChanged();
        }, Qt::QueuedConnection);
    });
}

void OrcraftMediaBridge::onMicReadyRead()
{
    if (!m_AudioIO || !m_MicUdp || m_MicPort == 0) {
        return;
    }
    m_MicPcmAccum.append(m_AudioIO->readAll());

    // Send 20ms chunks
    const int chunkBytes = (m_MicSampleRate / 50) * m_MicChannels * 2;
    while (m_MicPcmAccum.size() >= chunkBytes) {
        QByteArray chunk = m_MicPcmAccum.left(chunkBytes);
        m_MicPcmAccum.remove(0, chunkBytes);

        QByteArray pkt;
        pkt.resize(14 + chunk.size());
        char* d = pkt.data();
        std::memcpy(d, "OCMC", 4);
        std::memcpy(d + 4, &m_MicToken, 4);
        quint16 seq = m_MicSeq++;
        std::memcpy(d + 8, &seq, 2);
        quint16 rateDiv100 = static_cast<quint16>(m_MicSampleRate / 100);
        std::memcpy(d + 10, &rateDiv100, 2);
        d[12] = static_cast<char>(m_MicChannels);
        d[13] = 0;
        std::memcpy(d + 14, chunk.constData(), static_cast<size_t>(chunk.size()));

        m_MicUdp->writeDatagram(pkt, m_HostAddr, m_MicPort);
    }
}

void OrcraftMediaBridge::stopMicInternal(bool notifyHost)
{
    if (m_AudioSource) {
        m_AudioSource->stop();
        m_AudioSource->deleteLater();
        m_AudioSource = nullptr;
        m_AudioIO = nullptr;
    }
    if (m_MicUdp) {
        m_MicUdp->close();
        m_MicUdp->deleteLater();
        m_MicUdp = nullptr;
    }
    m_MicPort = 0;
    m_MicToken = 0;
    m_MicPcmAccum.clear();
    m_MicStatusText = QStringLiteral("Inactif");
    emit statusChanged();

    if (notifyHost && m_Computer != nullptr) {
        NvComputer* computer = m_Computer;
        QThreadPool::globalInstance()->start([computer]() {
            quint16 p = 0;
            quint32 t = 0;
            QString st;
            NvHTTP http(computer);
            http.controlOrcraftMic(false, p, t, st);
        });
    }
}

void OrcraftMediaBridge::setCamEnabled(bool enabled)
{
    if (!m_Started) {
        return;
    }
    if (enabled) {
        startCamInternal();
    } else {
        stopCamInternal(true);
    }
}

void OrcraftMediaBridge::setCamDeviceId(const QString& deviceId)
{
    Q_UNUSED(deviceId);
    if (m_Started && m_Preferences != nullptr && m_Preferences->camPassthrough) {
        stopCamInternal(false);
        startCamInternal();
    }
}

void OrcraftMediaBridge::startCamInternal()
{
    stopCamInternal(false);
    if (m_Computer == nullptr) {
        return;
    }

    m_CamStatusText = QStringLiteral("Initialisation de la caméra virtuelle...");
    emit statusChanged();

    NvComputer* computer = m_Computer;
    QString hostStr = resolveHostAddress();
    QPointer<OrcraftMediaBridge> self(this);

    QThreadPool::globalInstance()->start([self, computer, hostStr]() {
        quint16 port = 0;
        quint32 token = 0;
        QString status;
        NvHTTP http(computer);
        bool ok = http.controlOrcraftCam(true, port, token, status);

        QHostAddress addr(hostStr);
        if (addr.isNull()) {
            QHostInfo info = QHostInfo::fromName(hostStr);
            if (!info.addresses().isEmpty()) {
                addr = info.addresses().first();
            }
        }

        if (!self) {
            return;
        }
        QMetaObject::invokeMethod(self, [self, ok, port, token, addr]() {
            if (!self || !self->m_Started || !self->m_Preferences || !self->m_Preferences->camPassthrough) {
                return;
            }
            if (!ok || addr.isNull()) {
                self->m_CamStatusText = QStringLiteral("Impossible de démarrer la caméra virtuelle");
                emit self->statusChanged();
                return;
            }

            self->m_CamPort = port;
            self->m_CamToken = token;

            auto beginCameraCapture = [self, addr, port]() {
                if (!self || !self->m_Started || !self->m_Preferences || !self->m_Preferences->camPassthrough) {
                    return;
                }
                QCameraDevice selected = QMediaDevices::defaultVideoInput();
                QByteArray wantedId = QByteArray::fromBase64(self->m_Preferences->camDeviceId.toUtf8());
                if (!wantedId.isEmpty()) {
                    for (const QCameraDevice& dev : QMediaDevices::videoInputs()) {
                        if (dev.id() == wantedId) {
                            selected = dev;
                            break;
                        }
                    }
                }
#ifdef Q_OS_DARWIN
                std::string preferredName = selected.isNull() ? std::string() : selected.description().toStdString();
                NvComputer* computer = self->m_Computer;
                bool started = macStartCameraCapture(preferredName, [self, computer](const uint8_t* data, size_t len) {
                    if (!self || !self->m_Started || computer == nullptr || data == nullptr || len == 0) {
                        return;
                    }
                    if (self->m_CamFrameInFlight.exchange(true)) {
                        return;
                    }
                    QByteArray jpeg(reinterpret_cast<const char*>(data), static_cast<int>(len));
                    QThreadPool::globalInstance()->start([self, computer, jpeg]() {
                        NvHTTP http(computer);
                        http.sendOrcraftCamFrame(jpeg);
                        if (self) {
                            self->m_CamFrameInFlight.store(false);
                        }
                    });
                });
                if (started) {
                    self->m_CamStatusText = QStringLiteral("Actif → Orcraft Streaming Camera");
                } else {
                    self->m_CamStatusText = QStringLiteral("Impossible d'ouvrir la caméra macOS");
                }
                emit self->statusChanged();
#else
                if (selected.isNull()) {
                    self->m_CamStatusText = QStringLiteral("Aucune caméra détectée sur cet appareil");
                    emit self->statusChanged();
                    return;
                }

                self->m_Camera = new QCamera(selected, self);
                self->m_CaptureSession = new QMediaCaptureSession(self);
                self->m_VideoSink = new QVideoSink(self);
                connect(self->m_VideoSink, &QVideoSink::videoFrameChanged, self, &OrcraftMediaBridge::onVideoFrameChanged);
                self->m_CaptureSession->setCamera(self->m_Camera);
                self->m_CaptureSession->setVideoSink(self->m_VideoSink);
                self->m_CamThrottle.start();
                self->m_Camera->start();
                self->m_CamStatusText = QStringLiteral("Actif → Orcraft Streaming Camera");
                emit self->statusChanged();
#endif
            };

#ifdef Q_OS_DARWIN
            self->m_CamStatusText = QStringLiteral("Demande d'autorisation caméra macOS...");
            emit self->statusChanged();
            macRequestCameraPermission([self, beginCameraCapture](bool granted) {
                QMetaObject::invokeMethod(self, [self, granted, beginCameraCapture]() {
                    if (!self) return;
                    if (!granted) {
                        self->m_CamStatusText = QStringLiteral("Permission caméra refusée dans Réglages macOS");
                        emit self->statusChanged();
                        return;
                    }
                    beginCameraCapture();
                }, Qt::QueuedConnection);
            });
#else
            beginCameraCapture();
#endif
        }, Qt::QueuedConnection);
    });
}

void OrcraftMediaBridge::onVideoFrameChanged(const QVideoFrame& frame)
{
    if (!m_Started || m_Computer == nullptr || m_CamPort == 0) {
        return;
    }
    if (m_CamThrottle.isValid() && m_CamThrottle.elapsed() < 66) {  // ~15 fps cap over HTTPS
        return;
    }
    if (m_CamFrameInFlight.exchange(true)) {
        return;
    }
    m_CamThrottle.restart();

    QImage img = frame.toImage();
    if (img.isNull()) {
        m_CamFrameInFlight.store(false);
        return;
    }
    if (img.width() > 960 || img.height() > 540) {
        img = img.scaled(960, 540, Qt::KeepAspectRatio, Qt::FastTransformation);
    }

    QByteArray jpeg;
    QBuffer buf(&jpeg);
    buf.open(QIODevice::WriteOnly);
    img.save(&buf, "JPG", 70);
    if (jpeg.isEmpty()) {
        m_CamFrameInFlight.store(false);
        return;
    }

    NvComputer* computer = m_Computer;
    QPointer<OrcraftMediaBridge> self(this);
    QThreadPool::globalInstance()->start([self, computer, jpeg]() {
        NvHTTP http(computer);
        http.sendOrcraftCamFrame(jpeg);
        if (self) {
            self->m_CamFrameInFlight.store(false);
        }
    });
}

void OrcraftMediaBridge::stopCamInternal(bool notifyHost)
{
#ifdef Q_OS_DARWIN
    macStopCameraCapture();
#endif
    if (m_Camera) {
        m_Camera->stop();
        m_Camera->deleteLater();
        m_Camera = nullptr;
    }
    if (m_CaptureSession) {
        m_CaptureSession->deleteLater();
        m_CaptureSession = nullptr;
    }
    if (m_VideoSink) {
        m_VideoSink->deleteLater();
        m_VideoSink = nullptr;
    }
    if (m_CamTcp) {
        m_CamTcp->disconnectFromHost();
        m_CamTcp->deleteLater();
        m_CamTcp = nullptr;
    }
    m_CamPort = 0;
    m_CamToken = 0;
    m_CamStatusText = QStringLiteral("Inactif");
    emit statusChanged();

    if (notifyHost && m_Computer != nullptr) {
        NvComputer* computer = m_Computer;
        QThreadPool::globalInstance()->start([computer]() {
            quint16 p = 0;
            quint32 t = 0;
            QString st;
            NvHTTP http(computer);
            http.controlOrcraftCam(false, p, t, st);
        });
    }
}
