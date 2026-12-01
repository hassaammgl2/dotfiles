import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.state
import qs.components

Item {
    id: root

    implicitWidth: btn.implicitWidth
    implicitHeight: btn.implicitHeight

    property bool ignoreClick: false

    BarButton {
        id: btn
        anchors.centerIn: parent
        active: pop.visible
        icon: OsdState.brightnessIcon
        onClicked: event => {
            if (root.ignoreClick)
                return;
            pop.visible = !pop.visible;
        }
        onWheel: delta => {
            const step = delta > 0 ? 0.05 : -0.05;
            OsdState.setBri(OsdState.bri + step, true);
        }
    }

    PopupWindow {
        id: pop

        visible: false
        color: "transparent"
        implicitWidth: 300
        implicitHeight: 148
        onVisibleChanged: visible ? BarState.popupOpened() : BarState.popupClosed()
        grabFocus: true

        anchor {
            item: root
            edges: BarState.edge === "right" ? Edges.Left : (BarState.edge === "top" ? Edges.Bottom : (BarState.edge === "bottom" ? Edges.Top : Edges.Right))
            gravity: BarState.edge === "right" ? Edges.Left : (BarState.edge === "top" ? Edges.Bottom : (BarState.edge === "bottom" ? Edges.Top : Edges.Right))
            adjustment: PopupAdjustment.Slide
            margins.left: 44
            margins.right: 44
            margins.top: 12
            margins.bottom: 12
        }

        HyprlandFocusGrab {
            active: pop.visible
            windows: [pop]
            onCleared: {
                pop.visible = false;
                root.ignoreClick = true;
                Qt.callLater(() => {
                    root.ignoreClick = false;
                });
            }
        }

        Card {
            anchors.fill: parent
            radiusSize: 24
            alpha: 0.82
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 11
                        color: Theme.withAlpha(Theme.colors.accent, 0.16)

                        Text {
                            anchors.centerIn: parent
                            text: Theme.icons.brightness
                            color: Theme.colors.accent
                            font.family: Theme.font.icon
                            font.pixelSize: 16
                        }
                    }

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: "Brightness"
                            color: Theme.colors.text
                            font.family: Theme.font.ui
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: `${Math.round(OsdState.bri * 100)}%`
                            color: Theme.colors.textMuted
                            font.family: Theme.font.ui
                            font.pixelSize: 10
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    value: OsdState.bri
                    onApplied: next => OsdState.setBri(next, true)
                }
            }
        }
    }
}
