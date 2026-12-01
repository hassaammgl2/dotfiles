import QtQuick
import qs.theme

Rectangle {
    id: root

    property real alpha: 0.92
    property bool outlined: true
    property int radiusSize: Theme.r.md

    radius: radiusSize
    color: Theme.withAlpha(Theme.colors.surface, alpha)
    border.width: outlined ? 1 : 0
    border.color: Theme.withAlpha(Theme.colors.text, 0.06)

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(1, 1, 1, 0.035)
            }
            GradientStop {
                position: 0.6
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Qt.rgba(0, 0, 0, 0.05)
            }
        }
    }
}
