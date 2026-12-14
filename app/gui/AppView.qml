import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Controls.Material 2.2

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
    focus: true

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
                appGrid.currentIndex = directLaunchAppIndex
                if (appGrid.currentItem) {
                    appGrid.currentItem.launchOrResumeSelectedApp(false)
                }
                showGames = true
            }
        }
    }

    StackView.onDeactivating: {
        appModel.computerLost.disconnect(computerLost)
        activated = false
    }

    // Centered horizontal carousel with large rounded floating cards
    ListView {
        id: appGrid
        orientation: ListView.Horizontal
        spacing: 28
        height: 360
        width: Math.min(parent.width - 56, Math.max(260, contentWidth))
        anchors.centerIn: parent
        clip: contentWidth > width
        focus: true
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        model: appModel

        Component.onCompleted: {
            currentIndex = -1
        }

        ScrollBar.horizontal: ScrollBar {
            policy: appGrid.contentWidth > appGrid.width ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
        }

        delegate: ItemDelegate {
            id: appDelegate
            width: 256; height: 356;
            padding: 0
            background: Item {}
            highlighted: appGrid.activeFocus && appGrid.currentItem === this

            property alias appContextMenu: appContextMenuLoader.item
            property alias appNameText: appNameTextLoader.item

            // Staggered apparition animation when entering the Apps page
            property real entryProgress: 0.0
            property real entryOffsetY: (1.0 - entryProgress) * 28.0
            property real entryScale: 0.90 + 0.10 * entryProgress

            SequentialAnimation {
                id: appearAnim
                running: true
                PauseAnimation { duration: Math.min(index, 8) * 55 }
                NumberAnimation {
                    target: appDelegate
                    property: "entryProgress"
                    from: 0.0
                    to: 1.0
                    duration: 320
                    easing.type: Easing.OutCubic
                }
            }

            // Dim the app if it's hidden, multiplied by apparition progress
            opacity: (model.hidden ? 0.4 : 1.0) * entryProgress

            // Hidden probe Image to detect placeholder box art dimensions
            Image {
                id: appIconProbe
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

            // Soft floating shadow underneath the card
            Rectangle {
                anchors.horizontalCenter: cardWrapper.horizontalCenter
                anchors.top: cardWrapper.top
                anchors.topMargin: (parent.hovered || parent.highlighted) ? 10 : 6
                width: cardWrapper.width - 6
                height: cardWrapper.height
                radius: 18
                color: (parent.hovered || parent.highlighted) ? "#55000000" : "#38000000"
                scale: cardWrapper.scale
                Behavior on anchors.topMargin { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            // Large rounded floating card container
            Item {
                id: cardWrapper
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: appDelegate.entryOffsetY
                width: 248
                height: 332

                scale: ((parent.hovered || parent.highlighted) ? 1.035 : 1.0) * appDelegate.entryScale
                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                // Rounded box art clipped via anti-aliased QPainterPath
                OrcraftRoundedImage {
                    id: appIcon
                    anchors.fill: parent
                    source: model.boxart.toString()
                    radius: 16
                }

                // Crisp border (glows on hover/focus or green when running)
                Rectangle {
                    anchors.fill: parent
                    radius: 16
                    color: "transparent"
                    border.color: model.running
                                  ? "#22C55E"
                                  : ((parent.parent.hovered || parent.parent.highlighted) ? "#60A5FA" : "#26FFFFFF")
                    border.width: (model.running || parent.parent.hovered || parent.parent.highlighted) ? 2 : 1
                }

                // Running game overlay (Resume / Quit round buttons)
                Loader {
                    active: model.running
                    asynchronous: true
                    anchors.fill: parent

                    sourceComponent: Item {
                        RoundButton {
                            focusPolicy: Qt.NoFocus
                            anchors.horizontalCenterOffset: appIconProbe.isPlaceholder ? -50 : 0
                            anchors.verticalCenterOffset: appIconProbe.isPlaceholder ? -82 : -62
                            anchors.centerIn: parent
                            implicitWidth: 84
                            implicitHeight: 84

                            icon.source: "qrc:/res/play_arrow_FILL1_wght700_GRAD200_opsz48.svg"
                            icon.width: 72
                            icon.height: 72

                            onClicked: launchOrResumeSelectedApp(true)

                            ToolTip.text: qsTr("Resume Game")
                            ToolTip.delay: 1000
                            ToolTip.timeout: 3000
                            ToolTip.visible: hovered

                            Material.background: "#D0808080"
                        }

                        RoundButton {
                            focusPolicy: Qt.NoFocus
                            anchors.horizontalCenterOffset: appIconProbe.isPlaceholder ? 50 : 0
                            anchors.verticalCenterOffset: appIconProbe.isPlaceholder ? -82 : 62
                            anchors.centerIn: parent
                            implicitWidth: 84
                            implicitHeight: 84

                            icon.source: "qrc:/res/stop_FILL1_wght700_GRAD200_opsz48.svg"
                            icon.width: 72
                            icon.height: 72

                            onClicked: doQuitGame()

                            ToolTip.text: qsTr("Quit Game")
                            ToolTip.delay: 1000
                            ToolTip.timeout: 3000
                            ToolTip.visible: hovered

                            Material.background: "#D0808080"
                        }
                    }
                }

                // Title overlay only for placeholder box arts (same clean behavior as original)
                Loader {
                    id: appNameTextLoader
                    active: appIconProbe.isPlaceholder
                    width: parent.width
                    height: model.running ? 190 : parent.height
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom

                    sourceComponent: Label {
                        id: appNameText
                        text: model.name
                        font.pointSize: 22
                        leftPadding: 20
                        rightPadding: 20
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                    }
                }
            }

            ToolTip.text: model.name
            ToolTip.delay: 1000
            ToolTip.timeout: 5000
            ToolTip.visible: (hovered || highlighted) && (!appNameText || appNameText.truncated)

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
                onClicked: parent.pressAndHold()
            }

            Keys.onLeftPressed: appGrid.decrementCurrentIndex()
            Keys.onRightPressed: appGrid.incrementCurrentIndex()
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocus)

            Keys.onReturnPressed: {
                if (model.running) {
                    appContextMenu.open()
                } else {
                    clicked()
                }
            }

            Keys.onEnterPressed: {
                if (model.running) {
                    appContextMenu.open()
                } else {
                    clicked()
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
    }

    Row {
        anchors.centerIn: parent
        spacing: 5
        visible: appGrid.count === 0

        Label {
            text: qsTr("This computer doesn't seem to have any applications or some applications are hidden")
            font.pointSize: 20
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
        }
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
