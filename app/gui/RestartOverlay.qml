import QtQuick 2.15

Item {
    id: root
    property string frameSource: ""

    Rectangle {
        anchors.fill: parent
        color: "#090D1A"
    }

    Image {
        anchors.fill: parent
        source: root.frameSource
        fillMode: Image.PreserveAspectCrop
        smooth: true
        cache: false
    }

    Rectangle {
        anchors.fill: parent
        color: "#88070A14"
    }

    Column {
        anchors.centerIn: parent
        spacing: 20

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76
            height: 76
            radius: 38
            color: "#CC151B2E"
            border.color: "#44FFFFFF"
            border.width: 1

            Image {
                id: spinnerIcon
                anchors.centerIn: parent
                source: "qrc:/res/quickmenu/restart.svg"
                width: 38
                height: 38
                sourceSize.width: 76
                sourceSize.height: 76
                smooth: true

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 1100
                    loops: Animation.Infinite
                    running: true
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Redémarrage du streaming..."
            color: "#FFFFFF"
            font.pixelSize: 20
            font.weight: Font.DemiBold
        }
    }
}
