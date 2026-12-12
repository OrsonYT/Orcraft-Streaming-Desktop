import QtQuick 2.15

Item {
    width: 44
    height: 44

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: 38
        height: 38
        radius: 19
        color: (mouseArea.containsMouse || quickMenu.pillHovered) ? "#EE1A2036" : "#BB111524"
        border.color: (mouseArea.containsMouse || quickMenu.pillHovered) ? "#818CF8" : "#55FFFFFF"
        border.width: (mouseArea.containsMouse || quickMenu.pillHovered) ? 2 : 1

        Image {
            anchors.centerIn: parent
            source: "qrc:/res/moonlight.svg"
            width: 24
            height: 24
            sourceSize.width: 48
            sourceSize.height: 48
            smooth: true
            mipmap: true
        }

        MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: quickMenu.toggleMenu()
        }
    }
}
