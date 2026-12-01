import QtQuick
import qs.theme

// Material 3 switch.
Rectangle {
    id: root

    property bool checked: false
    property color tint: Theme.colors.accent

    signal clicked

    implicitWidth: 44
    implicitHeight: 24
    radius: height / 2
    color: checked ? tint : Theme.withAlpha(Theme.colors.text, 0.12)

    Behavior on color {
        ColorAnimation {
            duration: Theme.motion.fast
        }
    }

    Rectangle {
        width: checked ? 18 : 16
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: checked ? parent.width - width - 3 : 4
        color: Theme.colors.text

        Behavior on x {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Behavior on width {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.checked
            text: "✓"
            color: Theme.colors.background
            font.family: Theme.font.ui
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
