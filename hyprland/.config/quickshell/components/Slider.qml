import QtQuick
import qs.theme

// Material 3 slider: thick rounded track, animated fill and a round thumb.
Item {
    id: root

    property real value: 0
    property bool dimmed: false
    property color tint: Theme.colors.accent

    signal applied(real value)

    readonly property real clamped: Math.max(0, Math.min(1, value))

    implicitHeight: 26
    implicitWidth: 200

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 8
        radius: height / 2
        color: Theme.withAlpha(Theme.colors.text, 0.1)

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.max(height, parent.width * root.clamped)
            radius: height / 2
            color: root.dimmed ? Theme.colors.textMuted : root.tint

            Behavior on width {
                NumberAnimation {
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Rectangle {
        id: knob

        width: 18
        height: 18
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width, parent.width * root.clamped - width / 2))
        color: root.dimmed ? Theme.colors.textMuted : root.tint
        border.width: 2
        border.color: Theme.withAlpha(Theme.colors.background, 0.55)

        Behavior on x {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onPressed: event => root.applied(Math.max(0, Math.min(1, event.x / Math.max(1, width))))
        onPositionChanged: event => {
            if (pressed)
                root.applied(Math.max(0, Math.min(1, event.x / Math.max(1, width))));
        }
        onWheel: event => {
            const step = event.angleDelta.y > 0 ? 0.05 : -0.05;
            root.applied(Math.max(0, Math.min(1, root.clamped + step)));
            event.accepted = true;
        }
    }

    scale: area.pressed ? 1.02 : 1
}
