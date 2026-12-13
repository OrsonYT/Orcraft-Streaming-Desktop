#include "richpresencemanager.h"

#include <QCoreApplication>
#include <QDebug>
#include <QDir>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcessEnvironment>
#include <cstring>
#include <time.h>

RichPresenceManager::RichPresenceManager(StreamingPreferences& prefs, QString gameName)
    : m_GameName(std::move(gameName)),
      m_StartTimestamp(static_cast<int64_t>(time(nullptr)))
{
    if (!prefs.richPresence) {
        return;
    }

    if (connectDiscordIpc()) {
        m_DiscordActive = true;
        QJsonObject handshake;
        handshake.insert(QStringLiteral("v"), 1);
        handshake.insert(QStringLiteral("client_id"), QStringLiteral("1581755789444391045"));
        sendIpcFrame(0, QJsonDocument(handshake).toJson(QJsonDocument::Compact));
    }
}

RichPresenceManager::~RichPresenceManager()
{
    if (m_Socket != nullptr) {
        if (m_Socket->state() == QLocalSocket::ConnectedState) {
            QJsonObject args;
            args.insert(QStringLiteral("pid"), static_cast<qint64>(QCoreApplication::applicationPid()));
            QJsonObject payload;
            payload.insert(QStringLiteral("cmd"), QStringLiteral("SET_ACTIVITY"));
            payload.insert(QStringLiteral("args"), args);
            payload.insert(QStringLiteral("nonce"), QStringLiteral("orcraft-clear"));
            sendIpcFrame(1, QJsonDocument(payload).toJson(QJsonDocument::Compact));
            m_Socket->flush();
            m_Socket->disconnectFromServer();
        }
        delete m_Socket;
        m_Socket = nullptr;
    }
}

bool RichPresenceManager::connectDiscordIpc()
{
    m_Socket = new QLocalSocket();

#ifdef Q_OS_WIN
    for (int i = 0; i < 10; ++i) {
        QString pipeName = QStringLiteral("\\\\.\\pipe\\discord-ipc-%1").arg(i);
        m_Socket->connectToServer(pipeName);
        if (m_Socket->waitForConnected(150)) {
            return true;
        }
        m_Socket->abort();
    }
#else
    QStringList dirs;
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    for (const QString& var : {QStringLiteral("XDG_RUNTIME_DIR"), QStringLiteral("TMPDIR"), QStringLiteral("TMP"), QStringLiteral("TEMP")}) {
        QString val = env.value(var);
        if (!val.isEmpty()) {
            dirs.append(val);
        }
    }
    dirs.append(QStringLiteral("/tmp"));

    for (const QString& dir : dirs) {
        for (int i = 0; i < 10; ++i) {
            QString path = QDir(dir).filePath(QStringLiteral("discord-ipc-%1").arg(i));
            m_Socket->connectToServer(path);
            if (m_Socket->waitForConnected(150)) {
                return true;
            }
            m_Socket->abort();
        }
    }
#endif

    delete m_Socket;
    m_Socket = nullptr;
    return false;
}

void RichPresenceManager::sendIpcFrame(uint32_t opcode, const QByteArray& jsonPayload)
{
    if (m_Socket == nullptr || m_Socket->state() != QLocalSocket::ConnectedState) {
        return;
    }
    uint32_t len = static_cast<uint32_t>(jsonPayload.size());
    QByteArray frame;
    frame.resize(8 + jsonPayload.size());
    std::memcpy(frame.data(), &opcode, 4);
    std::memcpy(frame.data() + 4, &len, 4);
    std::memcpy(frame.data() + 8, jsonPayload.constData(), static_cast<size_t>(jsonPayload.size()));
    m_Socket->write(frame);
    m_Socket->flush();
}

void RichPresenceManager::runCallbacks()
{
    if (!m_DiscordActive || m_Socket == nullptr) {
        return;
    }

    if (m_Socket->state() != QLocalSocket::ConnectedState) {
        m_DiscordActive = false;
        return;
    }

    if (m_Socket->bytesAvailable() > 0 || m_Socket->waitForReadyRead(1)) {
        m_Socket->readAll();
        if (!m_ActivitySent) {
            m_ActivitySent = true;

            QJsonObject timestamps;
            timestamps.insert(QStringLiteral("start"), static_cast<qint64>(m_StartTimestamp));

            QJsonObject assets;
            assets.insert(QStringLiteral("large_image"), QStringLiteral("icon"));
            assets.insert(QStringLiteral("large_text"), QStringLiteral("Orcraft Streaming"));

            QJsonObject btnHost;
            btnHost.insert(QStringLiteral("label"), QStringLiteral("Orcraft Host (GitHub)"));
            btnHost.insert(QStringLiteral("url"), QStringLiteral("https://github.com/OrsonYT/Orcraft-Host"));

            QJsonObject btnSite;
            btnSite.insert(QStringLiteral("label"), QStringLiteral("Site officiel"));
            btnSite.insert(QStringLiteral("url"), QStringLiteral("https://streaming.orcraft.net"));

            QJsonArray buttons;
            buttons.append(btnHost);
            buttons.append(btnSite);

            QJsonObject activity;
            activity.insert(QStringLiteral("details"), QStringLiteral("Orcraft Streaming"));
            activity.insert(QStringLiteral("state"), QStringLiteral("Streaming ") + m_GameName);
            activity.insert(QStringLiteral("timestamps"), timestamps);
            activity.insert(QStringLiteral("assets"), assets);
            activity.insert(QStringLiteral("buttons"), buttons);

            QJsonObject args;
            args.insert(QStringLiteral("pid"), static_cast<qint64>(QCoreApplication::applicationPid()));
            args.insert(QStringLiteral("activity"), activity);

            QJsonObject payload;
            payload.insert(QStringLiteral("cmd"), QStringLiteral("SET_ACTIVITY"));
            payload.insert(QStringLiteral("args"), args);
            payload.insert(QStringLiteral("nonce"), QStringLiteral("orcraft-activity"));

            sendIpcFrame(1, QJsonDocument(payload).toJson(QJsonDocument::Compact));
        }
    }
}
