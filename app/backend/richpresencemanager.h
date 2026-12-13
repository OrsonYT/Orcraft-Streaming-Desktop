#pragma once

#include "settings/streamingpreferences.h"
#include <QLocalSocket>
#include <QString>
#include <cstdint>

class RichPresenceManager
{
public:
    RichPresenceManager(StreamingPreferences& prefs, QString gameName);
    ~RichPresenceManager();

    void runCallbacks();

private:
    bool connectDiscordIpc();
    void sendIpcFrame(uint32_t opcode, const QByteArray& jsonPayload);

    QLocalSocket* m_Socket = nullptr;
    QString m_GameName;
    int64_t m_StartTimestamp = 0;
    bool m_DiscordActive = false;
    bool m_ActivitySent = false;
};
