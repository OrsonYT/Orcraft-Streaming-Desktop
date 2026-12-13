#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <QUdpSocket>
#include <QTcpSocket>
#include <QAudioSource>
#include <QCamera>
#include <QMediaCaptureSession>
#include <QVideoSink>
#include <QVideoFrame>
#include <QElapsedTimer>
#include <QPointer>
#include <atomic>

class NvComputer;
class StreamingPreferences;

class OrcraftMediaBridge : public QObject
{
    Q_OBJECT

public:
    explicit OrcraftMediaBridge(NvComputer* computer, StreamingPreferences* prefs, QObject* parent = nullptr);
    ~OrcraftMediaBridge();

    void start();
    void stop();

    void setClipboardSyncEnabled(bool enabled);
    void setMicEnabled(bool enabled);
    void setMicDeviceId(const QString& deviceId);
    void setCamEnabled(bool enabled);
    void setCamDeviceId(const QString& deviceId);

    QString micStatusText() const { return m_MicStatusText; }
    QString camStatusText() const { return m_CamStatusText; }

signals:
    void statusChanged();

private slots:
    void onLocalClipboardChanged();
    void pollRemoteClipboard();
    void onMicReadyRead();
    void onVideoFrameChanged(const QVideoFrame& frame);

private:
    void startMicInternal();
    void stopMicInternal(bool notifyHost);
    void startCamInternal();
    void stopCamInternal(bool notifyHost);
    QString resolveHostAddress() const;

    NvComputer* m_Computer = nullptr;
    StreamingPreferences* m_Preferences = nullptr;

    // Clipboard sync
    QTimer* m_ClipboardTimer = nullptr;
    QString m_LastSyncedClipboard;
    bool m_SuppressLocalClipboard = false;
    std::atomic<bool> m_ClipboardPollInFlight {false};

    // Microphone passthrough
    QAudioSource* m_AudioSource = nullptr;
    QIODevice* m_AudioIO = nullptr;
    QUdpSocket* m_MicUdp = nullptr;
    QHostAddress m_HostAddr;
    quint16 m_MicPort = 0;
    quint32 m_MicToken = 0;
    quint16 m_MicSeq = 0;
    int m_MicSampleRate = 48000;
    int m_MicChannels = 1;
    QByteArray m_MicPcmAccum;
    QString m_MicStatusText = QStringLiteral("Inactif");

    // Camera passthrough
    QCamera* m_Camera = nullptr;
    QMediaCaptureSession* m_CaptureSession = nullptr;
    QVideoSink* m_VideoSink = nullptr;
    QTcpSocket* m_CamTcp = nullptr;
    quint16 m_CamPort = 0;
    quint32 m_CamToken = 0;
    QElapsedTimer m_CamThrottle;
    std::atomic<bool> m_CamFrameInFlight {false};
    QString m_CamStatusText = QStringLiteral("Inactif");

    bool m_Started = false;
};
