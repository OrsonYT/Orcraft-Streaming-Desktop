import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: root
    focus: true

    property int currentTab: 0
    readonly property real uiScale: Math.max(0.76, Math.min(1.30, Math.min(width / 1280.0, height / 720.0)))
    readonly property bool compactMode: width < 960
    readonly property int sidebarWidth: compactMode ? Math.round(148 * root.uiScale) : Math.round(196 * root.uiScale)
    readonly property var tabNames: [
        "General",
        "Video & display",
        "Audio",
        "Controllers & USB",
        "Network",
        "Help"
    ]

    Keys.onPressed: {
        if (event.key === Qt.Key_Escape) {
            quickMenu.closeMenu()
            event.accepted = true
        } else if ((event.key === Qt.Key_O || event.key === Qt.Key_Oslash ||
                    event.text.toLowerCase() === "o" || event.text.toLowerCase() === "ø") &&
                   (event.modifiers & Qt.AltModifier) &&
                   (event.modifiers & (Qt.ControlModifier | Qt.MetaModifier))) {
            quickMenu.closeMenu()
            event.accepted = true
        }
    }

    // Dimmed backdrop (click outside to close)
    Rectangle {
        anchors.fill: parent
        color: "#88070A14"

        MouseArea {
            anchors.fill: parent
            onClicked: quickMenu.closeMenu()
        }
    }

    // Top centered header: Quick Menu  [Moonlight icon]  WIN + ALT + O / CMD + OPT + O
    RowLayout {
        anchors.top: parent.top
        anchors.topMargin: quickMenu.topSafeInset + Math.round(18 * root.uiScale)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Math.round(16 * root.uiScale)

        Text {
            text: "Quick Menu"
            color: "#E2E8F0"
            font.pixelSize: Math.round(15 * root.uiScale)
            font.weight: Font.Medium
        }

        Rectangle {
            width: Math.round(38 * root.uiScale)
            height: Math.round(38 * root.uiScale)
            radius: width / 2
            color: "#EE1A2036"
            border.color: "#55FFFFFF"
            border.width: 1

            Image {
                anchors.centerIn: parent
                source: "qrc:/res/moonlight.svg"
                width: Math.round(26 * root.uiScale)
                height: Math.round(26 * root.uiScale)
                sourceSize.width: 52
                sourceSize.height: 52
                smooth: true
                mipmap: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: quickMenu.closeMenu()
            }
        }

        Text {
            text: quickMenu.isMacOS ? "CMD + OPT + O" : "WIN + ALT + O"
            color: "#94A3B8"
            font.pixelSize: Math.round(14 * root.uiScale)
            font.weight: Font.Medium
        }
    }

    // Helper for SVG toolbar icon button
    component SvgActionButton: ToolButton {
        property string iconSource: ""
        property string tooltipText: ""
        property color hoverBg: "#2A3352"
        implicitWidth: Math.round(38 * root.uiScale)
        implicitHeight: Math.round(38 * root.uiScale)
        ToolTip.visible: hovered
        ToolTip.text: tooltipText
        contentItem: Image {
            source: iconSource
            width: Math.round(20 * root.uiScale)
            height: Math.round(20 * root.uiScale)
            sourceSize.width: 40
            sourceSize.height: 40
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
            smooth: true
            mipmap: true
        }
        background: Rectangle {
            radius: Math.round(8 * root.uiScale)
            color: parent.hovered ? hoverBg : "transparent"
        }
    }

    // Main centered container (responsive across all window & screen sizes)
    Item {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Math.round((quickMenu.topSafeInset / 2) + 22 * root.uiScale)
        width: Math.min(parent.width - Math.round(32 * root.uiScale), Math.max(520, Math.min(parent.width * 0.88, 1380)))
        height: Math.min(parent.height - quickMenu.topSafeInset - Math.round(100 * root.uiScale), Math.max(400, Math.min(parent.height * 0.76, 820)))

        MouseArea {
            anchors.fill: parent
        }

        RowLayout {
            anchors.fill: parent
            spacing: Math.round(18 * root.uiScale)

        // LEFT CARD: Quick Menu
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Math.round(12 * root.uiScale)
            color: "#F2111626"
            border.color: "#26FFFFFF"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Header bar with title + 5 SVG action buttons
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(60 * root.uiScale)
                    color: "#FF171D32"
                    radius: Math.round(12 * root.uiScale)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(24 * root.uiScale)
                        anchors.rightMargin: Math.round(18 * root.uiScale)
                        spacing: Math.round(8 * root.uiScale)

                        Text {
                            text: "Quick Menu"
                            color: "#FFFFFF"
                            font.pixelSize: Math.round(17 * root.uiScale)
                            font.weight: Font.DemiBold
                            Layout.fillWidth: true
                        }

                        SvgActionButton {
                            iconSource: quickMenu.isFullscreen ? "qrc:/res/quickmenu/fullscreen_exit.svg" : "qrc:/res/quickmenu/fullscreen_enter.svg"
                            tooltipText: quickMenu.isFullscreen ? "Exit Fullscreen" : "Enter Fullscreen"
                            onClicked: quickMenu.toggleFullscreen()
                        }

                        SvgActionButton {
                            iconSource: quickMenu.isMouseLocked ? "qrc:/res/quickmenu/mouse_lock.svg" : "qrc:/res/quickmenu/mouse_unlock.svg"
                            tooltipText: quickMenu.isMouseLocked ? "Unlock Mouse" : "Lock Mouse"
                            onClicked: quickMenu.toggleMouseLock()
                        }

                        SvgActionButton {
                            iconSource: "qrc:/res/quickmenu/restart.svg"
                            tooltipText: "Restart Streaming"
                            onClicked: quickMenu.restartStream()
                        }

                        SvgActionButton {
                            iconSource: "qrc:/res/quickmenu/quit.svg"
                            tooltipText: "Quit Streaming"
                            onClicked: quickMenu.quitStream()
                        }

                        SvgActionButton {
                            iconSource: "qrc:/res/quickmenu/power.svg"
                            tooltipText: "Shut Down PC"
                            hoverBg: "#3B1E28"
                            onClicked: quickMenu.shutdownHost()
                        }
                    }
                }

                // Body: Left sidebar + Right content
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    // Sidebar tabs
                    Column {
                        Layout.preferredWidth: root.sidebarWidth
                        Layout.fillHeight: true
                        topPadding: Math.round(18 * root.uiScale)
                        spacing: Math.round(6 * root.uiScale)

                        Repeater {
                            model: root.tabNames
                            Rectangle {
                                width: root.sidebarWidth
                                height: Math.round(44 * root.uiScale)
                                color: root.currentTab === index ? "#2A3B5998" : "transparent"

                                Rectangle {
                                    width: Math.round(4 * root.uiScale)
                                    height: parent.height
                                    color: root.currentTab === index ? "#F59E0B" : "transparent"
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: Math.round(18 * root.uiScale)
                                    anchors.rightMargin: Math.round(10 * root.uiScale)
                                    elide: Text.ElideRight
                                    text: modelData
                                    color: root.currentTab === index ? "#FFFFFF" : "#94A3B8"
                                    font.pixelSize: Math.round(14 * root.uiScale)
                                    font.weight: root.currentTab === index ? Font.DemiBold : Font.Normal
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.currentTab = index
                                }
                            }
                        }
                    }

                    // Tab content area (scrollable & responsive)
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true

                        // TAB 0: General
                        Flickable {
                            anchors.fill: parent
                            visible: root.currentTab === 0
                            contentWidth: width
                            contentHeight: generalCol.implicitHeight + Math.round(56 * root.uiScale)
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            ColumnLayout {
                                id: generalCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Math.round(24 * root.uiScale)
                                spacing: Math.round(18 * root.uiScale)

                                Text {
                                    text: "General"
                                    color: "#FFFFFF"
                                    font.pixelSize: Math.round(24 * root.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Afficher l'icône Quick Menu"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Affiche le bouton rond en haut de l'écran pour ouvrir le Quick Menu."
                                            color: "#94A3B8"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.showQuickMenuIcon
                                        onToggled: quickMenu.showQuickMenuIcon = checked
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Copier-coller bidirectionnel"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Synchronise automatiquement le presse-papiers entre cet ordinateur et le PC Windows contrôlé."
                                            color: "#94A3B8"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.clipboardSync
                                        onToggled: quickMenu.clipboardSync = checked
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Déverrouiller la souris (sauvegardé)"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Garde le curseur libre entre cet appareil et Windows, mémorisé pour les prochains lancements."
                                            color: "#94A3B8"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: !quickMenu.isMouseLocked
                                        onToggled: quickMenu.toggleMouseLock()
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Discord Rich Presence"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Affiche votre session Orcraft Streaming sur votre profil Discord (effectif au prochain lancement)."
                                            color: "#94A3B8"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.richPresence
                                        onToggled: quickMenu.richPresence = checked
                                    }
                                }
                            }
                        }

                        // TAB 1: Video & display
                        Flickable {
                            anchors.fill: parent
                            visible: root.currentTab === 1
                            contentWidth: width
                            contentHeight: videoCol.implicitHeight + Math.round(56 * root.uiScale)
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            ColumnLayout {
                                id: videoCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Math.round(24 * root.uiScale)
                                spacing: Math.round(16 * root.uiScale)

                                Text {
                                    text: "Video & display"
                                    color: "#FFFFFF"
                                    font.pixelSize: Math.round(24 * root.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: "Resolution: " + quickMenu.resolutionText + " @ " + quickMenu.targetFps + " FPS"
                                    color: "#CBD5E1"
                                    font.pixelSize: Math.round(14 * root.uiScale)
                                }

                                Button {
                                    text: quickMenu.isFullscreen ? "Switch to Windowed Mode" : "Switch to Fullscreen Mode"
                                    onClicked: quickMenu.toggleFullscreen()
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(12 * root.uiScale)

                                    Text {
                                        text: "Mise à l'échelle Windows :"
                                        color: "#CBD5E1"
                                        font.pixelSize: Math.round(14 * root.uiScale)
                                    }

                                    ComboBox {
                                        id: qmWinScaleCombo
                                        textRole: "text"
                                        model: ListModel {
                                            id: qmWinScaleModel
                                            ListElement { text: "Auto (Ne pas modifier)"; val: 0 }
                                            ListElement { text: "100%"; val: 100 }
                                            ListElement { text: "125%"; val: 125 }
                                            ListElement { text: "150%"; val: 150 }
                                            ListElement { text: "175%"; val: 175 }
                                            ListElement { text: "200%"; val: 200 }
                                            ListElement { text: "225%"; val: 225 }
                                            ListElement { text: "250%"; val: 250 }
                                            ListElement { text: "300%"; val: 300 }
                                        }
                                        Component.onCompleted: {
                                            if (!quickMenu) return
                                            for (var i = 0; i < qmWinScaleModel.count; i++) {
                                                if (qmWinScaleModel.get(i).val === quickMenu.windowsDisplayScale) {
                                                    currentIndex = i
                                                    break
                                                }
                                            }
                                        }
                                        onActivated: {
                                            if (quickMenu) {
                                                quickMenu.windowsDisplayScale = qmWinScaleModel.get(currentIndex).val
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: "#22FFFFFF"
                                }

                                // Virtual Camera passthrough
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Caméra vers PC (Orcraft Streaming Camera)"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "⚠️ Fonctionne mal avec plus de 50 ms de latence. Retransmet la caméra sélectionnée vers la caméra virtuelle Windows."
                                            color: "#FBBF24"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.camPassthrough
                                        onToggled: quickMenu.camPassthrough = checked
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(12 * root.uiScale)
                                    Text {
                                        text: "Caméra source :"
                                        color: "#CBD5E1"
                                        font.pixelSize: Math.round(14 * root.uiScale)
                                    }
                                    ComboBox {
                                        id: qmCamDeviceCombo
                                        Layout.fillWidth: true
                                        textRole: "name"
                                        model: quickMenu ? quickMenu.availableVideoInputs() : []
                                        Component.onCompleted: {
                                            if (!quickMenu) return
                                            for (var i = 0; i < model.length; i++) {
                                                if (model[i].id === quickMenu.camDeviceId) {
                                                    currentIndex = i
                                                    break
                                                }
                                            }
                                        }
                                        onActivated: {
                                            if (quickMenu && currentIndex >= 0 && currentIndex < model.length) {
                                                quickMenu.camDeviceId = model[currentIndex].id
                                            }
                                        }
                                    }
                                }

                                Text {
                                    text: "Statut : " + quickMenu.camStatusText
                                    color: quickMenu.camPassthrough ? "#4ADE80" : "#94A3B8"
                                    font.pixelSize: Math.round(13 * root.uiScale)
                                }
                            }
                        }

                        // TAB 2: Audio
                        Flickable {
                            anchors.fill: parent
                            visible: root.currentTab === 2
                            contentWidth: width
                            contentHeight: audioCol.implicitHeight + Math.round(56 * root.uiScale)
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            ColumnLayout {
                                id: audioCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Math.round(24 * root.uiScale)
                                spacing: Math.round(16 * root.uiScale)

                                Text {
                                    text: "Audio"
                                    color: "#FFFFFF"
                                    font.pixelSize: Math.round(24 * root.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(16 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: Math.round(4 * root.uiScale)
                                        Text {
                                            text: "Microphone vers PC (Orcraft Streaming Microphone)"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "⚠️ Fonctionne mal avec plus de 50 ms de latence. Crée un micro virtuel sur Windows et retransmet l'entrée audio sélectionnée."
                                            color: "#FBBF24"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.WordWrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.micPassthrough
                                        onToggled: quickMenu.micPassthrough = checked
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(12 * root.uiScale)
                                    Text {
                                        text: "Entrée micro :"
                                        color: "#CBD5E1"
                                        font.pixelSize: Math.round(14 * root.uiScale)
                                    }
                                    ComboBox {
                                        id: qmMicDeviceCombo
                                        Layout.fillWidth: true
                                        textRole: "name"
                                        model: quickMenu ? quickMenu.availableAudioInputs() : []
                                        Component.onCompleted: {
                                            if (!quickMenu) return
                                            for (var i = 0; i < model.length; i++) {
                                                if (model[i].id === quickMenu.micDeviceId) {
                                                    currentIndex = i
                                                    break
                                                }
                                            }
                                        }
                                        onActivated: {
                                            if (quickMenu && currentIndex >= 0 && currentIndex < model.length) {
                                                quickMenu.micDeviceId = model[currentIndex].id
                                            }
                                        }
                                    }
                                }

                                Text {
                                    text: "Statut : " + quickMenu.micStatusText
                                    color: quickMenu.micPassthrough ? "#4ADE80" : "#94A3B8"
                                    font.pixelSize: Math.round(13 * root.uiScale)
                                }
                            }
                        }

                        // TAB 3: Controllers & USB
                        Flickable {
                            anchors.fill: parent
                            visible: root.currentTab === 3
                            contentWidth: width
                            contentHeight: ctrlCol.implicitHeight + Math.round(56 * root.uiScale)
                            boundsBehavior: Flickable.StopAtBounds
                            clip: true

                            ColumnLayout {
                                id: ctrlCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Math.round(24 * root.uiScale)
                                spacing: Math.round(14 * root.uiScale)

                                Text {
                                    text: "Controllers & USB"
                                    color: "#FFFFFF"
                                    font.pixelSize: Math.round(24 * root.uiScale)
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    text: "Manettes connectées : " + quickMenu.activeGamepads
                                    color: "#CBD5E1"
                                    font.pixelSize: Math.round(14 * root.uiScale)
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Inverser A/B et X/Y (Nintendo)"; color: "#FFFFFF"; font.pixelSize: Math.round(14 * root.uiScale); Layout.fillWidth: true }
                                    Switch { checked: quickMenu.swapFaceButtons; onToggled: quickMenu.swapFaceButtons = checked }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Forcer manette #1 toujours connectée"; color: "#FFFFFF"; font.pixelSize: Math.round(14 * root.uiScale); Layout.fillWidth: true }
                                    Switch { checked: quickMenu.forceSingleController; onToggled: quickMenu.forceSingleController = checked }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Contrôle souris à la manette (maintenir Start)"; color: "#FFFFFF"; font.pixelSize: Math.round(14 * root.uiScale); Layout.fillWidth: true }
                                    Switch { checked: quickMenu.gamepadMouse; onToggled: quickMenu.gamepadMouse = checked }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Entrées manette en arrière-plan"; color: "#FFFFFF"; font.pixelSize: Math.round(14 * root.uiScale); Layout.fillWidth: true }
                                    Switch { checked: quickMenu.backgroundGamepad; onToggled: quickMenu.backgroundGamepad = checked }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "Capturer les raccourcis système (Alt+Tab, Win…)"; color: "#FFFFFF"; font.pixelSize: Math.round(14 * root.uiScale); Layout.fillWidth: true }
                                    Switch { checked: quickMenu.captureSysKeys; onToggled: quickMenu.captureSysKeys = checked }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: "#22FFFFFF" }

                                Text {
                                    text: "Raccourcis clavier Windows rapides"
                                    color: "#E2E8F0"
                                    font.pixelSize: Math.round(14 * root.uiScale)
                                    font.weight: Font.Medium
                                }

                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Math.round(8 * root.uiScale)
                                    Button { text: "Ctrl+Alt+Suppr"; onClicked: quickMenu.sendWindowsShortcut("ctrl_alt_del") }
                                    Button { text: "Win+Tab"; onClicked: quickMenu.sendWindowsShortcut("win_tab") }
                                    Button { text: "Alt+Tab"; onClicked: quickMenu.sendWindowsShortcut("alt_tab") }
                                    Button { text: "Win+D (Bureau)"; onClicked: quickMenu.sendWindowsShortcut("win_d") }
                                    Button { text: "Win+L (Verrouiller)"; onClicked: quickMenu.sendWindowsShortcut("win_l") }
                                    Button { text: "Alt+F4"; onClicked: quickMenu.sendWindowsShortcut("alt_f4") }
                                    Button { text: "Gestionnaire tâches"; onClicked: quickMenu.sendWindowsShortcut("task_manager") }
                                }
                            }
                        }

                        // TAB 4: Network
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(28 * root.uiScale)
                            spacing: Math.round(20 * root.uiScale)
                            visible: root.currentTab === 4

                            Text {
                                text: "Network"
                                color: "#FFFFFF"
                                font.pixelSize: Math.round(26 * root.uiScale)
                                font.weight: Font.DemiBold
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(10 * root.uiScale)

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "Allocated bandwidth (Bitrate)"
                                        color: "#FFFFFF"
                                        font.pixelSize: Math.round(16 * root.uiScale)
                                        font.weight: Font.Medium
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        text: (bitrateSlider.value / 1000).toFixed(1) + " Mbps"
                                        color: "#818CF8"
                                        font.pixelSize: Math.round(16 * root.uiScale)
                                        font.weight: Font.Bold
                                    }
                                }

                                Slider {
                                    id: bitrateSlider
                                    Layout.fillWidth: true
                                    from: 1000
                                    to: 150000
                                    stepSize: 1000
                                    value: quickMenu.bitrateKbps
                                    onMoved: quickMenu.bitrateKbps = Math.round(value)
                                }

                                Text {
                                    text: quickMenu.adaptiveBitrate && quickMenu.liveBitrateKbps !== quickMenu.bitrateKbps
                                          ? ("Appliqué en direct • Bitrate actif : " + (quickMenu.liveBitrateKbps / 1000).toFixed(1) + " Mbps")
                                          : "Appliqué en direct sans redémarrer le stream."
                                    color: quickMenu.adaptiveBitrate && quickMenu.liveBitrateKbps !== quickMenu.bitrateKbps ? "#FBBF24" : "#94A3B8"
                                    font.pixelSize: Math.round(13 * root.uiScale)
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: "#1AFFFFFF"
                                    Layout.topMargin: Math.round(6 * root.uiScale)
                                    Layout.bottomMargin: Math.round(6 * root.uiScale)
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(12 * root.uiScale)

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            text: "Bitrate adaptatif"
                                            color: "#FFFFFF"
                                            font.pixelSize: Math.round(15 * root.uiScale)
                                            font.weight: Font.Medium
                                        }
                                        Text {
                                            text: "Ajuste automatiquement le bitrate en direct selon la qualité de ton réseau."
                                            color: "#94A3B8"
                                            font.pixelSize: Math.round(12 * root.uiScale)
                                            wrapMode: Text.Wrap
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Switch {
                                        checked: quickMenu.adaptiveBitrate
                                        onToggled: quickMenu.adaptiveBitrate = checked
                                    }
                                }

                                Button {
                                    text: "Restart Streaming Now"
                                    onClicked: quickMenu.restartStream()
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }

                        // TAB 5: Help
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(28 * root.uiScale)
                            spacing: Math.round(14 * root.uiScale)
                            visible: root.currentTab === 5

                            Text {
                                text: "Help"
                                color: "#FFFFFF"
                                font.pixelSize: Math.round(26 * root.uiScale)
                                font.weight: Font.DemiBold
                            }

                            Text {
                                text: (quickMenu.isMacOS ? "Cmd + Opt + O" : "Win + Alt + O") + "  —  Toggle Quick Menu\n" +
                                      "Ctrl + Alt + Shift + X  —  Toggle Fullscreen\n" +
                                      "Ctrl + Alt + Shift + Z  —  Toggle Mouse Lock\n" +
                                      "Ctrl + Alt + Shift + S  —  Toggle Stats Overlay\n" +
                                      "Ctrl + Alt + Shift + Q  —  Quit Streaming"
                                color: "#CBD5E1"
                                font.pixelSize: Math.round(14 * root.uiScale)
                                lineHeight: 1.65
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }
                }
            }
        }

        // RIGHT CARD: Usage stats
        Rectangle {
            visible: root.width >= 820
            Layout.preferredWidth: root.compactMode ? Math.round(230 * root.uiScale) : Math.round(300 * root.uiScale)
            Layout.fillHeight: true
            radius: Math.round(12 * root.uiScale)
            color: "#F2111626"
            border.color: "#26FFFFFF"
            border.width: 1

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(20 * root.uiScale)
                spacing: Math.round(14 * root.uiScale)

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Usage stats"
                        color: "#FFFFFF"
                        font.pixelSize: Math.round(16 * root.uiScale)
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                    }
                    Text {
                        text: "Last minute"
                        color: "#94A3B8"
                        font.pixelSize: Math.round(12 * root.uiScale)
                    }
                }

                ColumnLayout {
                    spacing: Math.round(4 * root.uiScale)
                    Text {
                        text: "Connection status"
                        color: "#94A3B8"
                        font.pixelSize: Math.round(12 * root.uiScale)
                    }
                    RowLayout {
                        spacing: Math.round(8 * root.uiScale)
                        Rectangle {
                            width: Math.round(11 * root.uiScale)
                            height: Math.round(11 * root.uiScale)
                            radius: width / 2
                            color: quickMenu.connectionStatusColor
                        }
                        Text {
                            text: quickMenu.connectionStatus
                            color: quickMenu.connectionStatusColor
                            font.pixelSize: Math.round(16 * root.uiScale)
                            font.weight: Font.DemiBold
                        }
                    }
                }

                component StatGraph: ColumnLayout {
                    property string label: ""
                    property string valueText: ""
                    property string unitText: ""
                    property color strokeColor: "#4ADE80"
                    property var samples: []
                    property real maxVal: 60

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(4 * root.uiScale)

                    Text {
                        text: label
                        color: "#94A3B8"
                        font.pixelSize: Math.round(12 * root.uiScale)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(10 * root.uiScale)

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: Math.round(58 * root.uiScale)
                            radius: Math.round(8 * root.uiScale)
                            color: "#FF171D32"
                            border.color: "#18FFFFFF"

                            Canvas {
                                id: graphCanvas
                                anchors.fill: parent
                                anchors.margins: 4

                                Connections {
                                    target: quickMenu
                                    function onStatsUpdated() { graphCanvas.requestPaint() }
                                }

                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.reset()
                                    if (!samples || samples.length < 2) return
                                    var w = width
                                    var h = height
                                    var m = maxVal > 0 ? maxVal : 1

                                    ctx.beginPath()
                                    for (var i = 0; i < samples.length; i++) {
                                        var x = (i / (samples.length - 1)) * w
                                        var v = Math.min(Math.max(samples[i], 0), m)
                                        var y = h - (v / m) * (h - 4) - 2
                                        if (i === 0) ctx.moveTo(x, y)
                                        else ctx.lineTo(x, y)
                                    }
                                    ctx.strokeStyle = strokeColor
                                    ctx.lineWidth = 2.0
                                    ctx.stroke()

                                    ctx.lineTo(w, h)
                                    ctx.lineTo(0, h)
                                    ctx.closePath()
                                    ctx.fillStyle = Qt.rgba(strokeColor.r, strokeColor.g, strokeColor.b, 0.22)
                                    ctx.fill()
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.preferredWidth: Math.round(56 * root.uiScale)
                            spacing: 0
                            Text {
                                text: valueText
                                color: "#FFFFFF"
                                font.pixelSize: Math.round(17 * root.uiScale)
                                font.weight: Font.Bold
                            }
                            Text {
                                text: unitText
                                color: "#94A3B8"
                                font.pixelSize: Math.round(11 * root.uiScale)
                            }
                        }
                    }
                }

                StatGraph {
                    label: "Frame rate"
                    valueText: Math.round(quickMenu.currentFps).toString()
                    unitText: "FPS"
                    strokeColor: "#4ADE80"
                    samples: quickMenu.fpsHistory
                    maxVal: Math.max(quickMenu.targetFps, 60)
                }

                StatGraph {
                    label: "Bandwidth"
                    valueText: quickMenu.currentBandwidthMbps.toFixed(1)
                    unitText: "Mbps"
                    strokeColor: "#38BDF8"
                    samples: quickMenu.bandwidthHistory
                    maxVal: Math.max(quickMenu.bitrateKbps / 1000.0, 20)
                }

                StatGraph {
                    label: "Latency"
                    valueText: quickMenu.currentLatencyMs.toFixed(1)
                    unitText: "ms"
                    strokeColor: "#FACC15"
                    samples: quickMenu.latencyHistory
                    maxVal: 100
                }

                StatGraph {
                    label: "Connection drops (packet loss)"
                    valueText: quickMenu.currentPacketLoss.toFixed(1)
                    unitText: "%"
                    strokeColor: "#F87171"
                    samples: quickMenu.packetLossHistory
                    maxVal: 10
                }
            }
        }
        }
    }
}
