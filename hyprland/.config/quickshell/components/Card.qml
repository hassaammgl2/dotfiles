import QtQuick
import qs.theme

// Material 3 surface with elevation, a subtle tonal wash and rounded corners.
Item {
    id: root

    default property alias content: body.data
    property int radiusSize: 24
    property real alpha: 0.82
    property bool outlined: true
    property color accentColor: Theme.colors.accent
    property alias color: bg.color
    property alias radius: bg.radius
    property alias borderColor: bg.border.color
    property alias borderWidth: bg.border.width

    Rectangle {
        id: bg

        anchors.fill: parent
        radius: root.radiusSize
        color: Theme.withAlpha(Theme.colors.surface, root.alpha)
        border.width: root.outlined ? 1 : 0
        border.color: Theme.withAlpha(Theme.colors.text, 0.07)
    }

    Rectangle {
        anchors.fill: bg
        radius: bg.radius
        z: 1
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(1, 1, 1, 0.04)
            }
            GradientStop {
                position: 0.55
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Qt.rgba(0, 0, 0, 0.07)
            }
        }
    }

    Item {
        id: body

        anchors.fill: parent
        z: 2
    }
}
