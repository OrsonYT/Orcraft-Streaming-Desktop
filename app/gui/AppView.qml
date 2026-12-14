import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Controls.Material 2.2
import QtQuick.Layouts 1.3

import AppModel 1.0
import ComputerModel 1.0
import ComputerManager 1.0
import SdlGamepadKeyNavigation 1.0

Item {
    id: appViewRoot
    property int computerIndex
    property AppModel appModel : createModel()
    property bool activated
    property bool showHiddenGames
    property bool showGames
    property string computerWallpaper: appModel.getComputerWallpaper()

    function computerLost()
    {
        // Go back to the PC view on PC loss
        stackView.pop()
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import AppModel 1.0; AppModel {}', parent, '')
        model.initialize(ComputerManager, computerIndex, showHiddenGames)
        return model
    }

    StackView.onActivated: {
        appModel.computerLost.connect(computerLost)
        activated = true
        appGrid.forceActiveFocus()

        // Highlight the first item if a gamepad is connected
        if (appGrid.currentIndex === -1 && SdlGamepadKeyNavigation.getConnectedGamepads() > 0) {
            appGrid.currentIndex = 0
        }

        if (!showGames && !showHiddenGames) {
            // Check if there's a direct launch app
            var directLaunchAppIndex = appModel.getDirectLaunchAppIndex();
            if (directLaunchAppIndex >= 0) {
                // Start the direct launch app if nothing else is running
                appGrid.currentIndex = directLaunchAppIndex
                if (appGrid.currentItem) {
                    appGrid.currentItem.launchOrResumeSelectedApp(false)
                }

                // Set showGames so we will not loop when the stream ends
                showGames = true
            }
        }
    }

    StackView.onDeactivating: {
        appModel.computerLost.disconnect(computerLost)
        activated = false
    }

    // Modern PC header banner + instant search bar
    Rectangle {
        id: headerBanner
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 68
        color: "#14161D"

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: "#1FFFFFFF"
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 24
            anchors.rightMargin: 24
            spacing: 16

            // Green status indicator dot
            Rectangle {
                width: 10
                height: 10
                radius: 5
                color: "#22C55E"
                Layout.alignment: Qt.AlignVCenter
            }

            // PC name + Hardware specs
            ColumnLayout {
                spacing: 2
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter

                Label {
                    text: appModel.getComputerName()
                    font.pixelSize: 18
                    font.bold: true
                    color: "#FFFFFF"
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: appModel.getComputerSpecs() ? appModel.getComputerSpecs() : qsTr("Orcraft Host")
                    font.pixelSize: 12
                    color: "#A1A1AA"
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // Instant search box
            Rectangle {
                Layout.preferredWidth: Math.min(300, Math.max(180, appViewRoot.width * 0.28))
                Layout.preferredHeight: 38
                Layout.alignment: Qt.AlignVCenter
                radius: 10
                color: "#1E222D"
                border.color: searchField.activeFocus ? "#60A5FA" : "#26FFFFFF"
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 6

                    TextInput {
                        id: searchField
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        color: "#FFFFFF"
                        selectionColor: "#3B82F6"
                        selectedTextColor: "#FFFFFF"
                        font.pixelSize: 13
                        clip: true

                        onTextChanged: appModel.setSearchFilter(text)

                        Label {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            text: qsTr("Rechercher une application...")
                            color: "#71717A"
                            font.pixelSize: 13
                            visible: searchField.text.length === 0
                        }
                    }

                    Rectangle {
                        visible: searchField.text.length > 0
                        width: 22
                        height: 22
                        radius: 11
                        color: clearSearchMouse.containsMouse ? "#40FFFFFF" : "#20FFFFFF"
                        Layout.alignment: Qt.AlignVCenter

                        Label {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 11
                            color: "#FFFFFF"
                        }

                        MouseArea {
                            id: clearSearchMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchField.text = ""
                                appGrid.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }
    }

    CenteredGridView {
        id: appGrid
        anchors.top: headerBanner.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        focus: true
        activeFocusOnTab: true
        topMargin: 22
        bottomMargin: 18
        cellWidth: 238; cellHeight: 312;
        model: appModel

        Component.onCompleted: {
            currentIndex = -1
        }

        delegate: NavigableItemDelegate {
            width: 222; height: 296;
            grid: appGrid
            padding: 0
            background: Item {}

            property alias appContextMenu: appContextMenuLoader.item

            // Dim the app if it's hidden
            opacity: model.hidden ? 0.4 : 1.0

            // Hidden probe Image to detect placeholder box art dimensions
            Image {
                id: boxArtProbe
                visible: false
                source: model.boxart
                property bool isPlaceholder: false
                onSourceSizeChanged: {
                    if (!model.appCollectorGame &&
                        ((sourceSize.width === 130 && sourceSize.height === 180) ||
                         (sourceSize.width === 628 && sourceSize.height === 888) ||
                         (sourceSize.width === 200 && sourceSize.height === 266)))
                    {
                        isPlaceholder = true
                    } else {
                        isPlaceholder = false
                    }
                }
            }

            // Rounded animated app card
            Rectangle {
                id: appCard
                anchors.centerIn: parent
                width: 212
                height: 284
                radius: 14
                color: "#171922"
                border.color: model.running
                              ? "#22C55E"
                              : ((parent.hovered || parent.highlighted) ? "#60A5FA" : "#24FFFFFF")
                border.width: (model.running || parent.hovered || parent.highlighted) ? 2 : 1

                scale: (parent.hovered || parent.highlighted) ? 1.03 : 1.0
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                // Box art or PC wallpaper (for Desktop) with crisp anti-aliased rounded corners
                OrcraftRoundedImage {
                    id: appCover
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: 13
                    source: model.isDesktop ? appViewRoot.computerWallpaper : model.boxart.toString()
                    visible: model.isDesktop || !boxArtProbe.isPlaceholder
                }

                // Modern gradient fallback when boxart is a generic placeholder
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: 13
                    visible: !model.isDesktop && boxArtProbe.isPlaceholder
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#252A3B" }
                        GradientStop { position: 1.0; color: "#12141C" }
                    }

                    Label {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -24
                        text: model.name.length > 0 ? model.name.charAt(0).toUpperCase() : "A"
                        font.pixelSize: 56
                        font.bold: true
                        color: "#38FFFFFF"
                    }
                }

                // Bottom dark gradient scrim for crisp title legibility
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 1
                    height: parent.height * 0.46
                    radius: 13
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#00000000" }
                        GradientStop { position: 0.45; color: "#8C0A0C12" }
                        GradientStop { position: 1.0; color: "#F00A0C12" }
                    }
                }

                // Top-left badge: "En cours" (green) or "Bureau Windows" (for Desktop)
                Rectangle {
                    visible: model.running || model.isDesktop
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.margins: 10
                    height: 24
                    width: statusBadgeRow.implicitWidth + 16
                    radius: 8
                    color: model.running ? "#E616A34A" : "#B310131C"
                    border.color: model.running ? "#4ADE80" : "#30FFFFFF"
                    border.width: 1

                    Row {
                        id: statusBadgeRow
                        anchors.centerIn: parent
                        spacing: 5

                        Rectangle {
                            visible: model.running
                            width: 7
                            height: 7
                            radius: 4
                            color: "#FFFFFF"
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Label {
                            text: model.running ? qsTr("En cours") : qsTr("Bureau Windows")
                            font.pixelSize: 11
                            font.bold: true
                            color: "#FFFFFF"
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                // Top-right favorite star badge when pinned
                Rectangle {
                    visible: model.pinned
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.margins: 10
                    width: 26
                    height: 26
                    radius: 13
                    color: "#CC10131C"
                    border.color: "#F59E0B"
                    border.width: 1

                    Label {
                        anchors.centerIn: parent
                        text: "★"
                        font.pixelSize: 13
                        color: "#FBBF24"
                    }
                }

                // Quick Resume / Quit action buttons when running
                Row {
                    visible: model.running
                    anchors.centerIn: parent
                    spacing: 10

                    Rectangle {
                        width: 86
                        height: 36
                        radius: 10
                        color: resumeBtnMouse.containsMouse ? "#16A34A" : "#E622C55E"

                        Label {
                            anchors.centerIn: parent
                            text: qsTr("Reprendre")
                            font.pixelSize: 12
                            font.bold: true
                            color: "#FFFFFF"
                        }

                        MouseArea {
                            id: resumeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: launchOrResumeSelectedApp(true)
                        }
                    }

                    Rectangle {
                        width: 74
                        height: 36
                        radius: 10
                        color: quitBtnMouse.containsMouse ? "#DC2626" : "#E6EF4444"

                        Label {
                            anchors.centerIn: parent
                            text: qsTr("Quitter")
                            font.pixelSize: 12
                            font.bold: true
                            color: "#FFFFFF"
                        }

                        MouseArea {
                            id: quitBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: doQuitGame()
                        }
                    }
                }

                // App title at bottom of card
                Label {
                    id: appNameLabel
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.bottomMargin: 12
                    text: model.name
                    font.pixelSize: 15
                    font.bold: true
                    color: "#FFFFFF"
                    maximumLineCount: 2
                    wrapMode: Text.Wrap
                    elide: Text.ElideRight
                }
            }

            ToolTip.text: model.name
            ToolTip.delay: 900
            ToolTip.timeout: 4000
            ToolTip.visible: (hovered || highlighted) && appNameLabel.truncated

            function launchOrResumeSelectedApp(quitExistingApp)
            {
                var runningId = appModel.getRunningAppId()
                if (runningId !== 0 && runningId !== model.appid) {
                    if (quitExistingApp) {
                        quitAppDialog.appName = appModel.getRunningAppName()
                        quitAppDialog.segueToStream = true
                        quitAppDialog.nextAppName = model.name
                        quitAppDialog.nextAppIndex = index
                        quitAppDialog.open()
                    }
                    return
                }

                var component = Qt.createComponent("StreamSegue.qml")
                var segue = component.createObject(stackView, {
                                                       "appName": model.name,
                                                       "session": appModel.createSessionForApp(index),
                                                       "isResume": runningId === model.appid
                                                   })
                stackView.push(segue)
            }

            onClicked: {
                if (!model.running) {
                    launchOrResumeSelectedApp(true)
                }
            }

            onPressAndHold: {
                if (appContextMenu.popup) {
                    appContextMenu.popup()
                } else {
                    appContextMenu.open()
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: {
                    parent.pressAndHold()
                }
            }

            Keys.onReturnPressed: {
                if (model.running) {
                    appContextMenu.open()
                }
            }

            Keys.onEnterPressed: {
                if (model.running) {
                    appContextMenu.open()
                }
            }

            Keys.onMenuPressed: {
                appContextMenu.open()
            }

            function doQuitGame() {
                quitAppDialog.appName = appModel.getRunningAppName()
                quitAppDialog.segueToStream = false
                quitAppDialog.open()
            }

            Loader {
                id: appContextMenuLoader
                asynchronous: true
                sourceComponent: NavigableMenu {
                    id: appContextMenu
                    initiator: appContextMenuLoader.parent
                    NavigableMenuItem {
                        text: model.running ? qsTr("Resume Game") : qsTr("Launch Game")
                        onTriggered: launchOrResumeSelectedApp(true)
                    }
                    NavigableMenuItem {
                        text: qsTr("Quit Game")
                        onTriggered: doQuitGame()
                        visible: model.running
                    }
                    NavigableMenuItem {
                        checkable: true
                        checked: model.pinned
                        text: qsTr("Épingler en favoris")
                        onTriggered: appModel.setAppPinned(model.index, !model.pinned)
                    }
                    NavigableMenuItem {
                        checkable: true
                        checked: model.directLaunch
                        text: qsTr("Direct Launch")
                        onTriggered: appModel.setAppDirectLaunch(model.index, !model.directLaunch)
                        enabled: !model.hidden

                        ToolTip.text: qsTr("Launch this app immediately when the host is selected, bypassing the app selection grid.")
                        ToolTip.delay: 1000
                        ToolTip.timeout: 3000
                        ToolTip.visible: hovered
                    }
                    NavigableMenuItem {
                        checkable: true
                        checked: model.hidden
                        text: qsTr("Hide Game")
                        onTriggered: appModel.setAppHidden(model.index, !model.hidden)
                        enabled: model.hidden || (!model.running && !model.directLaunch)

                        ToolTip.text: qsTr("Hide this game from the app grid. To access hidden games, right-click on the host and choose %1.").arg(qsTr("View All Apps"))
                        ToolTip.delay: 1000
                        ToolTip.timeout: 5000
                        ToolTip.visible: hovered
                    }
                }
            }
        }

        Row {
            anchors.centerIn: parent
            spacing: 5
            visible: appGrid.count === 0

            Label {
                text: searchField.text.length > 0
                      ? qsTr("Aucune application ne correspond à « %1 »").arg(searchField.text)
                      : qsTr("This computer doesn't seem to have any applications or some applications are hidden")
                font.pixelSize: 18
                color: "#A1A1AA"
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.Wrap
            }
        }

        ScrollBar.vertical: ScrollBar {}
    }

    NavigableMessageDialog {
        id: quitAppDialog
        property string appName : ""
        property bool segueToStream : false
        property string nextAppName: ""
        property int nextAppIndex: 0
        text: qsTr("Are you sure you want to quit %1? Any unsaved progress will be lost.").arg(appName)
        standardButtons: Dialog.Yes | Dialog.No

        function quitApp() {
            var component = Qt.createComponent("QuitSegue.qml")
            var params = {"appName": appName, "quitRunningAppFn": function() { appModel.quitRunningApp() }}
            if (segueToStream) {
                params.nextAppName = nextAppName
                params.nextSession = appModel.createSessionForApp(nextAppIndex)
            } else {
                params.nextAppName = null
                params.nextSession = null
            }

            stackView.push(component.createObject(stackView, params))
        }

        onAccepted: quitApp()
    }
}
