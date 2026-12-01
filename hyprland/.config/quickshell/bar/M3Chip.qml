import QtQuick
import qs.theme

// Small tonal chip used in bar popups (speeds, status, etc.).
Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property bool subtle: false

    implicitWidth: chipRow.implicitWidth + 20
    implicitHeight: 24
    radius: 12
    color: Theme.withAlpha(Theme.colors.text, root.subtle ? 0.04 : 0.07)

    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: Theme.colors.textMuted
            font.family: Theme.font.ui
            font.pixelSize: 10
            font.weight: Font.Bold
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Theme.colors.textSecondary
            font.family: Theme.font.ui
            font.pixelSize: 10
            font.weight: Font.Medium
        }
    }
}
