import QtQuick 2.9
import QtQuick.Controls 2.2
import QtQuick.Layouts 1.3

import ComputerModel 1.0

import ComputerManager 1.0
import StreamingPreferences 1.0
import SystemProperties 1.0
import SdlGamepadKeyNavigation 1.0

Item {
    id: pcViewRoot
    property ComputerModel computerModel : createModel()
    objectName: qsTr("Computers")
    focus: true

    // Note: Any initialization done here that is critical for streaming must
    // also be done in CliStartStreamSegue.qml, since this code does not run
    // for command-line initiated streams.
    StackView.onActivated: {
        // Setup signals on CM
        ComputerManager.computerAddCompleted.connect(addComplete)
        pcGrid.forceActiveFocus()

        // Highlight the first item if a gamepad is connected
        if (pcGrid.currentIndex === -1 && SdlGamepadKeyNavigation.getConnectedGamepads() > 0) {
            pcGrid.currentIndex = 0
        }
    }

    StackView.onDeactivating: {
        ComputerManager.computerAddCompleted.disconnect(addComplete)
    }

    function pairingComplete(error)
    {
        // Close the PIN dialog
        pairDialog.close()

        // Display a failed dialog if we got an error
        if (error !== undefined) {
            errorDialog.text = error
            errorDialog.helpText = ""
            errorDialog.open()
        }
    }

    function addComplete(success, detectedPortBlocking)
    {
        if (!success) {
            errorDialog.text = qsTr("Unable to connect to the specified PC.")

            if (detectedPortBlocking) {
                errorDialog.text += "\n\n" + qsTr("This PC's Internet connection is blocking Moonlight. Streaming over the Internet may not work while connected to this network.")
            }
            else {
                errorDialog.helpText = qsTr("Click the Help button for possible solutions.")
            }

            errorDialog.open()
        }
    }

    function createModel()
    {
        var model = Qt.createQmlObject('import ComputerModel 1.0; ComputerModel {}', parent, '')
        model.initialize(ComputerManager)
        model.pairingCompleted.connect(pairingComplete)
        model.connectionTestCompleted.connect(testConnectionDialog.connectionTestComplete)
        return model
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: pcGrid.top
        anchors.bottomMargin: 22
        spacing: 8
        visible: pcGrid.count === 0

        BusyIndicator {
            id: searchSpinner
            visible: StreamingPreferences.enableMdns
            running: visible
        }

        Label {
            height: searchSpinner.height
            elide: Label.ElideRight
            text: StreamingPreferences.enableMdns ? qsTr("Searching for compatible hosts on your local network...")
                                                  : qsTr("Automatic PC discovery is disabled. Add your PC manually.")
            font.pixelSize: 18
            color: "#D4D4D8"
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
        }
    }

    // Centered horizontal carousel matching mobile layout (PC cards + big "Ajouter un PC" card)
    ListView {
        id: pcGrid
        orientation: ListView.Horizontal
        spacing: 24
        height: 284
        width: Math.min(parent.width - 48, Math.max(260, contentWidth))
        anchors.centerIn: parent
        clip: contentWidth > width
        focus: true
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        model: computerModel

        Component.onCompleted: {
            currentIndex = -1
        }

        ScrollBar.horizontal: ScrollBar {
            policy: pcGrid.contentWidth > pcGrid.width ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
        }

        // Big dark rounded "Ajouter un PC" card aligned flush with PC cards
        footer: Item {
            width: (pcGrid.count > 0 ? 24 : 0) + 244
            height: 278

            Rectangle {
                id: addPcCard
                anchors.top: parent.top
                anchors.topMargin: 4
                anchors.right: parent.right
                width: 244
                height: 254
                radius: 16
                color: addPcMouse.containsMouse ? "#1E222E" : "#16181F"
                border.color: addPcMouse.containsMouse ? "#60A5FA" : "#26FFFFFF"
                border.width: addPcMouse.containsMouse ? 2 : 1
                scale: addPcMouse.containsMouse ? 1.02 : 1.0
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                Column {
                    anchors.centerIn: parent
                    spacing: 18

                    // Circular "+" icon matching iOS
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 56
                        height: 56
                        radius: 28
                        color: "transparent"
                        border.color: "#FFFFFF"
                        border.width: 3

                        Rectangle {
                            anchors.centerIn: parent
                            width: 24
                            height: 3
                            radius: 2
                            color: "#FFFFFF"
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 3
                            height: 24
                            radius: 2
                            color: "#FFFFFF"
                        }
                    }

                    Label {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: qsTr("Ajouter un PC")
                        font.pixelSize: 18
                        font.bold: true
                        color: "#F4F4F5"
                    }
                }

                MouseArea {
                    id: addPcMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: addPcDialog.open()
                }
            }
        }

        delegate: ItemDelegate {
            width: 416; height: 278;
            padding: 0
            background: Item {}
            highlighted: pcGrid.activeFocus && pcGrid.currentItem === this

            Keys.onLeftPressed: pcGrid.decrementCurrentIndex()
            Keys.onRightPressed: pcGrid.incrementCurrentIndex()
            Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocus)
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()

            property alias pcContextMenu : pcContextMenuLoader.item

        Item {
            id: cardContainer
            anchors.top: parent.top
            anchors.topMargin: 4
            anchors.horizontalCenter: parent.horizontalCenter
            width: 412
            height: 254
            scale: (parent.hovered || parent.highlighted) ? 1.02 : 1.0
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            // Wallpaper background with anti-aliased rounded corners
            OrcraftRoundedImage {
                id: cardWallpaper
                anchors.fill: parent
                source: model.wallpaper
                radius: 16
                dimmed: !model.online && !model.statusUnknown
            }

            // Bottom dark gradient overlay for crisp text legibility
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.height * 0.62
                radius: 16
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#00000000" }
                    GradientStop { position: 0.45; color: "#70000000" }
                    GradientStop { position: 1.0; color: "#DD000000" }
                }
            }

            // Subtle crisp border (highlighted on hover/focus)
            Rectangle {
                anchors.fill: parent
                radius: 14
                color: "transparent"
                border.width: (parent.parent.hovered || parent.parent.highlighted) ? 2 : 1
                border.color: (parent.parent.hovered || parent.parent.highlighted) ? "#F59E0B" : "#33FFFFFF"
            }

            // Top-left connection pill badge (Windows App style)
            Rectangle {
                id: topBadge
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.top: parent.top
                anchors.topMargin: 12
                height: 24
                width: badgeRow.implicitWidth + 16
                radius: 6
                color: "#99111114"
                border.width: 1
                border.color: "#22FFFFFF"

                Row {
                    id: badgeRow
                    anchors.centerIn: parent
                    spacing: 6

                    Image {
                        visible: !model.statusUnknown && (!model.online || !model.paired)
                        source: !model.online ? "qrc:/res/warning_FILL1_wght300_GRAD200_opsz24.svg" : "qrc:/res/baseline-lock-24px.svg"
                        width: 13
                        height: 13
                        sourceSize.width: 13
                        sourceSize.height: 13
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Label {
                        text: model.statusUnknown ? qsTr("Connexion...")
                              : (!model.online ? qsTr("Hors ligne")
                              : (!model.paired ? qsTr("Non appairé")
                              : (model.busy ? qsTr("En cours") : qsTr("PC Connection"))))
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: "#F4F4F5"
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Top-right quick customize button (visible on hover)
            Rectangle {
                id: menuBtn
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.top: parent.top
                anchors.topMargin: 10
                width: 28
                height: 28
                radius: 8
                color: menuBtnMouse.containsMouse ? "#CC27272A" : "#88111114"
                border.width: 1
                border.color: "#28FFFFFF"
                visible: parent.parent.hovered || parent.parent.highlighted

                Label {
                    anchors.centerIn: parent
                    text: "⋯"
                    color: "#FFFFFF"
                    font.pixelSize: 15
                    font.bold: true
                }

                MouseArea {
                    id: menuBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (pcContextMenu.popup) {
                            pcContextMenu.popup()
                        } else {
                            pcContextMenu.open()
                        }
                    }
                }
            }

            // Center spinner when status is unknown
            BusyIndicator {
                id: statusUnknownSpinner
                anchors.centerIn: parent
                width: 44
                height: 44
                visible: model.statusUnknown
                running: visible
            }

            // Bottom-left PC name + hardware specs
            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                anchors.bottomMargin: 12
                spacing: 2

                Label {
                    id: pcNameText
                    text: model.name
                    width: parent.width
                    font.pixelSize: 19
                    font.bold: true
                    color: "#FFFFFF"
                    elide: Text.ElideRight
                }

                Label {
                    id: pcSpecsText
                    text: model.specs
                    width: parent.width
                    font.pixelSize: 13
                    color: "#D4D4D8"
                    elide: Text.ElideRight
                }
            }
        }

        // Bottom glowing status indicator pill (green = online & paired, amber = unpaired, dim = offline)
        Rectangle {
            id: onlineBar
            anchors.top: cardContainer.bottom
            anchors.topMargin: 9
            anchors.horizontalCenter: parent.horizontalCenter
            width: model.online ? 56 : 30
            height: 4
            radius: 2
            color: model.statusUnknown ? "#71717A"
                   : (model.online ? (model.paired ? "#22C55E" : "#F59E0B") : "#3F3F46")
        }

        // Display a tooltip with the full name and specs if truncated
        ToolTip.text: model.name + (model.specs ? ("\n" + model.specs) : "")
        ToolTip.delay: 800
        ToolTip.timeout: 5000
        ToolTip.visible: (hovered || highlighted) && (pcNameText.truncated || pcSpecsText.truncated)

        Loader {
            id: pcContextMenuLoader
            asynchronous: true
            sourceComponent: NavigableMenu {
                id: pcContextMenu
                initiator: pcContextMenuLoader.parent
                MenuItem {
                    text: qsTr("PC Status: %1").arg(model.online ? qsTr("Online") : qsTr("Offline"))
                    font.bold: true
                    enabled: false
                }
                NavigableMenuItem {
                    text: qsTr("View All Apps")
                    onTriggered: {
                        var component = Qt.createComponent("AppView.qml")
                        var appView = component.createObject(stackView, {"computerIndex": index, "objectName": model.name, "showHiddenGames": true})
                        stackView.push(appView)
                    }
                    visible: model.online && model.paired
                }
                NavigableMenuItem {
                    text: qsTr("Wake PC")
                    onTriggered: computerModel.wakeComputer(index)
                    visible: !model.online && model.wakeable
                }
                NavigableMenuItem {
                    text: qsTr("Test Network")
                    onTriggered: {
                        computerModel.testConnectionForComputer(index)
                        testConnectionDialog.open()
                    }
                }

                NavigableMenuItem {
                    text: qsTr("Rename PC")
                    onTriggered: {
                        renamePcDialog.pcIndex = index
                        renamePcDialog.originalName = model.name
                        renamePcDialog.open()
                    }
                }
                NavigableMenuItem {
                    text: qsTr("Personnaliser le fond d'écran")
                    onTriggered: {
                        wallpaperDialog.pcIndex = index
                        wallpaperDialog.currentWallpaper = model.wallpaper
                        wallpaperDialog.open()
                    }
                }
                NavigableMenuItem {
                    text: qsTr("Delete PC")
                    onTriggered: {
                        deletePcDialog.pcIndex = index
                        deletePcDialog.pcName = model.name
                        deletePcDialog.open()
                    }
                }
                NavigableMenuItem {
                    text: qsTr("View Details")
                    onTriggered: {
                        showPcDetailsDialog.pcDetails = model.details
                        showPcDetailsDialog.open()
                    }
                }
            }
        }

        onClicked: {
            if (model.online) {
                if (!model.serverSupported) {
                    errorDialog.text = qsTr("The version of GeForce Experience on %1 is not supported by this build of Moonlight. You must update Moonlight to stream from %1.").arg(model.name)
                    errorDialog.helpText = ""
                    errorDialog.open()
                }
                else if (model.paired) {
                    // go to game view
                    var component = Qt.createComponent("AppView.qml")
                    var appView = component.createObject(stackView, {"computerIndex": index, "objectName": model.name})
                    stackView.push(appView)
                }
                else {
                    var pin = computerModel.generatePinString()

                    // Kick off pairing in the background
                    computerModel.pairComputer(index, pin)

                    // Display the pairing dialog
                    pairDialog.pin = pin
                    pairDialog.open()
                }
            } else if (!model.online) {
                // Using open() here because it may be activated by keyboard
                pcContextMenu.open()
            }
        }

        onPressAndHold: {
            // popup() ensures the menu appears under the mouse cursor
            if (pcContextMenu.popup) {
                pcContextMenu.popup()
            }
            else {
                // Qt 5.9 doesn't have popup()
                pcContextMenu.open()
            }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton;
            onClicked: {
                parent.pressAndHold()
            }
        }

        Keys.onMenuPressed: {
            // We must use open() here so the menu is positioned on
            // the ItemDelegate and not where the mouse cursor is
            pcContextMenu.open()
        }

        Keys.onDeletePressed: {
            deletePcDialog.pcIndex = index
            deletePcDialog.pcName = model.name
            deletePcDialog.open()
        }
        }
    }

    ErrorMessageDialog {
        id: errorDialog

        // Using Setup-Guide here instead of Troubleshooting because it's likely that users
        // will arrive here by forgetting to enable GameStream or not forwarding ports.
        helpUrl: "https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide"
    }

    NavigableMessageDialog {
        id: pairDialog
        closePolicy: Popup.CloseOnEscape

        // don't allow edits to the rest of the window while open
        property string pin : "0000"
        text:qsTr("Please enter %1 on your host PC. This dialog will close when pairing is completed.").arg(pin)+"\n\n"+
             qsTr("If your host PC is running Sunshine, navigate to the Sunshine web UI to enter the PIN.")
        standardButtons: Dialog.Cancel
        onRejected: {
            // FIXME: We should interrupt pairing here
        }
    }

    NavigableMessageDialog {
        id: deletePcDialog
        // don't allow edits to the rest of the window while open
        property int pcIndex : -1
        property string pcName : ""
        text: qsTr("Are you sure you want to remove '%1'?").arg(pcName)
        standardButtons: Dialog.Yes | Dialog.No

        onAccepted: {
            computerModel.deleteComputer(pcIndex)
        }
    }

    NavigableMessageDialog {
        id: testConnectionDialog
        closePolicy: Popup.CloseOnEscape
        standardButtons: Dialog.Ok

        onAboutToShow: {
            testConnectionDialog.text = qsTr("Moonlight is testing your network connection to determine if any required ports are blocked.") + "\n\n" + qsTr("This may take a few seconds…")
            showSpinner = true
        }

        function connectionTestComplete(result, blockedPorts)
        {
            if (result === -1) {
                text = qsTr("The network test could not be performed because none of Moonlight's connection testing servers were reachable from this PC. Check your Internet connection or try again later.")
                imageSrc = "qrc:/res/baseline-warning-24px.svg"
            }
            else if (result === 0) {
                text = qsTr("This network does not appear to be blocking Moonlight. If you still have trouble connecting, check your PC's firewall settings.") + "\n\n" + qsTr("If you are trying to stream over the Internet, install the Moonlight Internet Hosting Tool on your gaming PC and run the included Internet Streaming Tester to check your gaming PC's Internet connection.")
                imageSrc = "qrc:/res/baseline-check_circle_outline-24px.svg"
            }
            else {
                text = qsTr("Your PC's current network connection seems to be blocking Moonlight. Streaming over the Internet may not work while connected to this network.") + "\n\n" + qsTr("The following network ports were blocked:") + "\n"
                text += blockedPorts
                imageSrc = "qrc:/res/baseline-error_outline-24px.svg"
            }

            // Stop showing the spinner and show the image instead
            showSpinner = false
        }
    }

    NavigableDialog {
        id: renamePcDialog
        property string label: qsTr("Enter the new name for this PC:")
        property string originalName
        property int pcIndex : -1;

        standardButtons: Dialog.Ok | Dialog.Cancel

        onOpened: {
            // Force keyboard focus on the textbox so keyboard navigation works
            editText.forceActiveFocus()
        }

        onClosed: {
            editText.clear()
        }

        onAccepted: {
            if (editText.text) {
                computerModel.renameComputer(pcIndex, editText.text)
            }
        }

        ColumnLayout {
            Label {
                text: renamePcDialog.label
                font.bold: true
            }

            TextField {
                id: editText
                placeholderText: renamePcDialog.originalName
                Layout.fillWidth: true
                focus: true

                Keys.onReturnPressed: {
                    renamePcDialog.accept()
                }

                Keys.onEnterPressed: {
                    renamePcDialog.accept()
                }
            }
        }
    }

    NavigableDialog {
        id: wallpaperDialog
        property int pcIndex: -1
        property string currentWallpaper: ""
        property var presets: [
            "qrc:/gui/wallpapers/orcraft_wp_1.jpg",
            "qrc:/gui/wallpapers/orcraft_wp_2.jpg",
            "qrc:/gui/wallpapers/orcraft_wp_3.jpg",
            "qrc:/gui/wallpapers/orcraft_wp_4.jpg",
            "qrc:/gui/wallpapers/orcraft_wp_5.jpg",
            "qrc:/gui/wallpapers/orcraft_wp_6.jpg"
        ]

        standardButtons: Dialog.Close

        ColumnLayout {
            spacing: 12
            width: 440

            Label {
                text: qsTr("Choisir un fond d'écran pour ce PC")
                font.bold: true
                font.pixelSize: 15
            }

            GridLayout {
                columns: 3
                rowSpacing: 10
                columnSpacing: 10
                Layout.fillWidth: true

                Repeater {
                    model: wallpaperDialog.presets
                    Item {
                        Layout.preferredWidth: 136
                        Layout.preferredHeight: 84

                        OrcraftRoundedImage {
                            anchors.fill: parent
                            source: modelData
                            radius: 10
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 10
                            color: "transparent"
                            border.width: wallpaperDialog.currentWallpaper === modelData ? 3 : 1
                            border.color: wallpaperDialog.currentWallpaper === modelData ? "#F59E0B" : "#33FFFFFF"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                wallpaperDialog.currentWallpaper = modelData
                                computerModel.setComputerWallpaper(wallpaperDialog.pcIndex, modelData)
                            }
                        }
                    }
                }
            }

            Button {
                text: qsTr("Importer une image personnalisée...")
                Layout.fillWidth: true
                onClicked: {
                    var picked = computerModel.pickCustomWallpaper()
                    if (picked && picked.length > 0) {
                        wallpaperDialog.currentWallpaper = picked
                        computerModel.setComputerWallpaper(wallpaperDialog.pcIndex, picked)
                        wallpaperDialog.close()
                    }
                }
            }
        }
    }

    NavigableMessageDialog {
        id: showPcDetailsDialog
        property string pcDetails : "";
        text: showPcDetailsDialog.pcDetails
        imageSrc: "qrc:/res/baseline-help_outline-24px.svg"
        standardButtons: Dialog.Ok
    }
}
