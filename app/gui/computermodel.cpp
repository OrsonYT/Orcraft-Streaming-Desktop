#include "computermodel.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QPainter>
#include <QPainterPath>
#include <QProcess>
#include <QRegularExpression>
#include <QRunnable>
#include <QStandardPaths>
#include <QThreadPool>
#include <QUrl>

#ifdef Q_OS_DARWIN
extern std::string macPickImageFile();
#elif defined(Q_OS_WIN)
#include <windows.h>
#include <commdlg.h>
#endif

OrcraftRoundedImage::OrcraftRoundedImage(QQuickItem* parent)
    : QQuickPaintedItem(parent)
{
    setAntialiasing(true);
    setRenderTarget(QQuickPaintedItem::FramebufferObject);
}

void OrcraftRoundedImage::setSource(const QString& src)
{
    if (m_Source == src) {
        return;
    }
    m_Source = src;
    reloadImage();
    emit sourceChanged();
    update();
}

void OrcraftRoundedImage::setRadius(qreal r)
{
    if (qFuzzyCompare(m_Radius, r)) {
        return;
    }
    m_Radius = r;
    emit radiusChanged();
    update();
}

void OrcraftRoundedImage::setDimmed(bool d)
{
    if (m_Dimmed == d) {
        return;
    }
    m_Dimmed = d;
    emit dimmedChanged();
    update();
}

void OrcraftRoundedImage::reloadImage()
{
    QString path = m_Source;
    if (path.startsWith("qrc:/")) {
        path = ":" + path.mid(4);
    } else if (path.startsWith("file://")) {
        path = QUrl(path).toLocalFile();
    }
    m_Image = QImage(path);
    if (m_Image.isNull()) {
        m_Image = QImage(":/gui/wallpapers/orcraft_wp_1.jpg");
    }
}

void OrcraftRoundedImage::paint(QPainter* painter)
{
    const QRectF bounds(0, 0, width(), height());
    if (bounds.isEmpty()) {
        return;
    }

    painter->setRenderHint(QPainter::Antialiasing, true);
    painter->setRenderHint(QPainter::SmoothPixmapTransform, true);

    QPainterPath clipPath;
    clipPath.addRoundedRect(bounds, m_Radius, m_Radius);
    painter->setClipPath(clipPath);

    if (!m_Image.isNull()) {
        QSizeF imgSize = m_Image.size();
        imgSize.scale(bounds.size(), Qt::KeepAspectRatioByExpanding);
        QRectF target(
            (bounds.width() - imgSize.width()) * 0.5,
            (bounds.height() - imgSize.height()) * 0.5,
            imgSize.width(),
            imgSize.height()
        );
        painter->drawImage(target, m_Image);
    } else {
        painter->fillRect(bounds, QColor("#1e1e24"));
    }

    if (m_Dimmed) {
        painter->fillRect(bounds, QColor(0, 0, 0, 120));
    }
}

ComputerModel::ComputerModel(QObject* object)
    : QAbstractListModel(object) {}

void ComputerModel::initialize(ComputerManager* computerManager)
{
    m_ComputerManager = computerManager;
    connect(m_ComputerManager, &ComputerManager::computerStateChanged,
            this, &ComputerModel::handleComputerStateChanged);
    connect(m_ComputerManager, &ComputerManager::pairingCompleted,
            this, &ComputerModel::handlePairingCompleted);

    m_Computers = m_ComputerManager->getComputers();
}

QVariant ComputerModel::data(const QModelIndex& index, int role) const
{
    if (!index.isValid()) {
        return QVariant();
    }

    Q_ASSERT(index.row() >= 0 && index.row() < m_Computers.count());

    NvComputer* computer = m_Computers[index.row()];
    QReadLocker lock(&computer->lock);

    switch (role) {
    case NameRole:
        return computer->name;
    case OnlineRole:
        return computer->state == NvComputer::CS_ONLINE;
    case PairedRole:
        return computer->pairState == NvComputer::PS_PAIRED;
    case BusyRole:
        return computer->currentGameId != 0;
    case WakeableRole:
        return !computer->macAddress.isEmpty();
    case StatusUnknownRole:
        return computer->state == NvComputer::CS_UNKNOWN;
    case ServerSupportedRole:
        return computer->isSupportedServerVersion;
    case SpecsRole: {
        if (!computer->hardwareSpecs.isEmpty()) {
            return computer->hardwareSpecs;
        }
        if (!computer->gpuModel.isEmpty()) {
            return computer->gpuModel;
        }
        return computer->isNvidiaServerSoftware ? tr("NVIDIA GameStream") : tr("Orcraft Host");
    }
    case WallpaperRole: {
        if (!computer->wallpaperPath.isEmpty()) {
            return computer->wallpaperPath;
        }
        return QStringLiteral("qrc:/gui/wallpapers/orcraft_wp_1.jpg");
    }
    case DetailsRole: {
        QString state, pairState;

        switch (computer->state) {
        case NvComputer::CS_ONLINE:
            state = tr("Online");
            break;
        case NvComputer::CS_OFFLINE:
            state = tr("Offline");
            break;
        default:
            state = tr("Unknown");
            break;
        }

        switch (computer->pairState) {
        case NvComputer::PS_PAIRED:
            pairState = tr("Paired");
            break;
        case NvComputer::PS_NOT_PAIRED:
            pairState = tr("Unpaired");
            break;
        default:
            pairState = tr("Unknown");
            break;
        }

        return tr("Name: %1").arg(computer->name) + '\n' +
               tr("Status: %1").arg(state) + '\n' +
               tr("Active Address: %1").arg(computer->activeAddress.toString()) + '\n' +
               tr("UUID: %1").arg(computer->uuid) + '\n' +
               tr("Local Address: %1").arg(computer->localAddress.toString()) + '\n' +
               tr("Remote Address: %1").arg(computer->remoteAddress.toString()) + '\n' +
               tr("IPv6 Address: %1").arg(computer->ipv6Address.toString()) + '\n' +
               tr("Manual Address: %1").arg(computer->manualAddress.toString()) + '\n' +
               tr("MAC Address: %1").arg(computer->macAddress.isEmpty() ? tr("Unknown") : QString(computer->macAddress.toHex(':'))) + '\n' +
               tr("Pair State: %1").arg(pairState) + '\n' +
               tr("Running Game ID: %1").arg(computer->state == NvComputer::CS_ONLINE ? QString::number(computer->currentGameId) : tr("Unknown")) + '\n' +
               tr("HTTPS Port: %1").arg(computer->state == NvComputer::CS_ONLINE ? QString::number(computer->activeHttpsPort) : tr("Unknown"));
    }
    default:
        return QVariant();
    }
}

int ComputerModel::rowCount(const QModelIndex& parent) const
{
    // We should not return a count for valid index values,
    // only the parent (which will not have a "valid" index).
    if (parent.isValid()) {
        return 0;
    }

    return m_Computers.count();
}

QHash<int, QByteArray> ComputerModel::roleNames() const
{
    QHash<int, QByteArray> names;

    names[NameRole] = "name";
    names[OnlineRole] = "online";
    names[PairedRole] = "paired";
    names[BusyRole] = "busy";
    names[WakeableRole] = "wakeable";
    names[StatusUnknownRole] = "statusUnknown";
    names[ServerSupportedRole] = "serverSupported";
    names[DetailsRole] = "details";
    names[SpecsRole] = "specs";
    names[WallpaperRole] = "wallpaper";

    return names;
}

Session* ComputerModel::createSessionForCurrentGame(int computerIndex)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    NvComputer* computer = m_Computers[computerIndex];

    // We must currently be streaming a game to use this function
    Q_ASSERT(computer->currentGameId != 0);

    for (NvApp& app : computer->appList) {
        if (app.id == computer->currentGameId) {
            return new Session(computer, app);
        }
    }

    // We have a current running app but it's not in our app list
    Q_ASSERT(false);
    return nullptr;
}

void ComputerModel::deleteComputer(int computerIndex)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    beginRemoveRows(QModelIndex(), computerIndex, computerIndex);

    // m_Computer[computerIndex] will be deleted by this call
    m_ComputerManager->deleteHost(m_Computers[computerIndex]);

    // Remove the now invalid item
    m_Computers.removeAt(computerIndex);

    endRemoveRows();
}

class DeferredWakeHostTask : public QRunnable
{
public:
    DeferredWakeHostTask(NvComputer* computer)
        : m_Computer(computer) {}

    void run()
    {
        m_Computer->wake();
    }

private:
    NvComputer* m_Computer;
};

void ComputerModel::wakeComputer(int computerIndex)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    DeferredWakeHostTask* wakeTask = new DeferredWakeHostTask(m_Computers[computerIndex]);
    QThreadPool::globalInstance()->start(wakeTask);
}

void ComputerModel::renameComputer(int computerIndex, QString name)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    m_ComputerManager->renameHost(m_Computers[computerIndex], name);
}

void ComputerModel::setComputerWallpaper(int computerIndex, QString wallpaper)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    NvComputer* computer = m_Computers[computerIndex];
    QString finalPath = wallpaper;

    if (!wallpaper.isEmpty() && !wallpaper.startsWith("qrc:/")) {
        QString localSrc = wallpaper.startsWith("file://") ? QUrl(wallpaper).toLocalFile() : wallpaper;
        QImage img(localSrc);
        if (!img.isNull()) {
            if (img.width() > 1280 || img.height() > 720) {
                img = img.scaled(1280, 720, Qt::KeepAspectRatioByExpanding, Qt::SmoothTransformation);
            }
            QString wpDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/wallpapers";
            QDir().mkpath(wpDir);
            QString uuidSafe;
            {
                QReadLocker lock(&computer->lock);
                uuidSafe = computer->uuid;
            }
            uuidSafe.replace(QRegularExpression("[^a-zA-Z0-9_-]"), "_");
            QString dst = wpDir + "/" + uuidSafe + ".jpg";
            if (img.save(dst, "JPG", 88)) {
                finalPath = QUrl::fromLocalFile(dst).toString();
            }
        }
    }

    {
        QWriteLocker lock(&computer->lock);
        computer->wallpaperPath = finalPath;
    }

    m_ComputerManager->clientSideAttributeUpdated(computer);
}

QString ComputerModel::pickCustomWallpaper()
{
#ifdef Q_OS_DARWIN
    std::string chosen = macPickImageFile();
    return chosen.empty() ? QString() : QString::fromUtf8(chosen.c_str());
#elif defined(Q_OS_WIN)
    wchar_t fileBuf[MAX_PATH] = {};
    OPENFILENAMEW ofn {};
    ofn.lStructSize = sizeof(ofn);
    ofn.lpstrFilter = L"Images (*.png;*.jpg;*.jpeg;*.webp;*.bmp)\0*.png;*.jpg;*.jpeg;*.webp;*.bmp\0All Files (*.*)\0*.*\0";
    ofn.lpstrFile = fileBuf;
    ofn.nMaxFile = MAX_PATH;
    ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;
    if (GetOpenFileNameW(&ofn)) {
        return QString::fromWCharArray(fileBuf);
    }
    return QString();
#else
    QProcess proc;
    proc.start("zenity", {"--file-selection", "--title=Choisir un fond d'écran", "--file-filter=Images | *.png *.jpg *.jpeg *.webp *.bmp"});
    if (proc.waitForFinished(60000) && proc.exitCode() == 0) {
        return QString::fromUtf8(proc.readAllStandardOutput()).trimmed();
    }
    return QString();
#endif
}

QString ComputerModel::generatePinString()
{
    return m_ComputerManager->generatePinString();
}

class DeferredTestConnectionTask : public QObject, public QRunnable
{
    Q_OBJECT
public:
    void run()
    {
        unsigned int portTestResult = LiTestClientConnectivity("qt.conntest.moonlight-stream.org", 443, ML_PORT_FLAG_ALL);
        if (portTestResult == ML_TEST_RESULT_INCONCLUSIVE) {
            emit connectionTestCompleted(-1, QString());
        }
        else {
            char blockedPorts[512];
            LiStringifyPortFlags(portTestResult, "\n", blockedPorts, sizeof(blockedPorts));
            emit connectionTestCompleted(portTestResult, QString(blockedPorts));
        }
    }

signals:
    void connectionTestCompleted(int result, QString blockedPorts);
};

void ComputerModel::testConnectionForComputer(int)
{
    DeferredTestConnectionTask* testConnectionTask = new DeferredTestConnectionTask();
    QObject::connect(testConnectionTask, &DeferredTestConnectionTask::connectionTestCompleted,
                     this, &ComputerModel::connectionTestCompleted);
    QThreadPool::globalInstance()->start(testConnectionTask);
}

void ComputerModel::pairComputer(int computerIndex, QString pin)
{
    Q_ASSERT(computerIndex >= 0 && computerIndex < m_Computers.count());

    m_ComputerManager->pairHost(m_Computers[computerIndex], pin);
}

void ComputerModel::handlePairingCompleted(NvComputer*, QString error)
{
    emit pairingCompleted(error.isEmpty() ? QVariant() : error);
}

void ComputerModel::handleComputerStateChanged(NvComputer* computer)
{
    QVector<NvComputer*> newComputerList = m_ComputerManager->getComputers();

    // Reset the model if the structural layout of the list has changed
    if (m_Computers != newComputerList) {
        beginResetModel();
        m_Computers = newComputerList;
        endResetModel();
    }
    else {
        // Let the view know that this specific computer changed
        int index = m_Computers.indexOf(computer);
        emit dataChanged(createIndex(index, 0), createIndex(index, 0));
    }
}

#include "computermodel.moc"
