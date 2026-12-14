import QtQuick 2.15

Item {
    width: quickMenu.poorConnection ? 264 : 44
    height: 44

    // Compact Quick Menu circle (normal state) or sleek Black Dynamic Island (poor connection)
    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: quickMenu.poorConnection ? 256 : 38
        height: 38
        radius: 19
        color: quickMenu.poorConnection
               ? "#F5050608"
               : ((mouseArea.containsMouse || quickMenu.pillHovered) ? "#EE1A2036" : "#BB111524")
        border.color: quickMenu.poorConnection
                      ? "#88EF4444"
                      : ((mouseArea.containsMouse || quickMenu.pillHovered) ? "#818CF8" : "#55FFFFFF")
        border.width: quickMenu.poorConnection ? 1 : ((mouseArea.containsMouse || quickMenu.pillHovered) ? 2 : 1)

        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        // Normal Quick Menu logo centered when connection is OK
        Image {
            visible: !quickMenu.poorConnection
            anchors.centerIn: parent
            source: "qrc:/res/moonlight.svg"
            width: 24
            height: 24
            sourceSize.width: 48
            sourceSize.height: 48
            smooth: true
            mipmap: true
        }

        // Dynamic Island content when connection is poor
        Row {
            visible: quickMenu.poorConnection
            anchors.centerIn: parent
            spacing: 10

            // Red performance speedometer icon
            Canvas {
                id: perfIcon
                width: 20
                height: 20
                anchors.verticalCenter: parent.verticalCenter
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.strokeStyle = "#EF4444"
                    ctx.fillStyle = "#EF4444"
                    ctx.lineWidth = 2.0
                    ctx.lineCap = "round"

                    // Gauge arc
                    ctx.beginPath()
                    ctx.arc(10, 12, 7.5, Math.PI * 0.85, Math.PI * 2.15, false)
                    ctx.stroke()

                    // Needle pointing low/red
                    ctx.beginPath()
                    ctx.moveTo(10, 12)
                    ctx.lineTo(14.8, 7.2)
                    ctx.stroke()

                    // Center pivot dot
                    ctx.beginPath()
                    ctx.arc(10, 12, 1.8, 0, Math.PI * 2)
                    ctx.fill()
                }
            }

            Text {
                text: "Mauvaise connexion"
                color: "#FFFFFF"
                font.pixelSize: 13
                font.weight: Font.DemiBold
                anchors.verticalCenter: parent.verticalCenter
            }

            // Subtle pulsing red status dot
            Rectangle {
                width: 7
                height: 7
                radius: 4
                color: "#EF4444"
                anchors.verticalCenter: parent.verticalCenter

                SequentialAnimation on opacity {
                    running: quickMenu.poorConnection
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 650 }
                    NumberAnimation { to: 1.0; duration: 650 }
                }
            }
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
