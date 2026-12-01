import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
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

    readonly property bool muted: !OsdState.ready || OsdState.muted

    BarButton {
        id: btn
        anchors.centerIn: parent
        active: pop.visible
        icon: OsdState.volumeIcon
        iconColor: OsdState.muted ? Colors.color8 : Colors.foreground
        onClicked: event => {
            if (root.ignoreClick)
                return;
            if (event.button === Qt.RightButton) {
                OsdState.volumeMute(true);
                return;
            }
            pop.visible = !pop.visible;
        }
        onWheel: delta => {
            const step = delta > 0 ? 0.05 : -0.05;
            OsdState.setVol(OsdState.vol + step, true);
        }
    }

    PopupWindow {
        id: pop

        visible: false
        color: "transparent"
        implicitWidth: 300
        implicitHeight: 360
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
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        radius: 11
                        color: Theme.withAlpha(root.muted ? Theme.colors.textMuted : Theme.colors.accent, 0.16)

                        Text {
                            anchors.centerIn: parent
                            text: root.muted ? Theme.icons.volumeMute : Theme.icons.volume
                            color: root.muted ? Theme.colors.textMuted : Theme.colors.accent
                            font.family: Theme.font.icon
                            font.pixelSize: 16
                        }
                    }

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: "Sound"
                            color: Theme.colors.text
                            font.family: Theme.font.ui
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: root.muted ? "muted" : `${Math.round(OsdState.vol * 100)}%`
                            color: Theme.colors.textMuted
                            font.family: Theme.font.ui
                            font.pixelSize: 10
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Toggle {
                        checked: OsdState.ready && !OsdState.muted
                        onClicked: OsdState.volumeMute(true)
                    }
                }

                Slider {
                    Layout.fillWidth: true
                    value: OsdState.vol
                    dimmed: OsdState.muted
                    onApplied: next => OsdState.setVol(next, true)
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 10
                        color: Theme.withAlpha(OsdState.micMuted ? Theme.colors.textMuted : Theme.colors.accent, 0.14)

                        Text {
                            anchors.centerIn: parent
                            text: OsdState.micMuted ? Theme.icons.micOff : Theme.icons.mic
                            color: OsdState.micMuted ? Theme.colors.textMuted : Theme.colors.accent
                            font.family: Theme.font.icon
                            font.pixelSize: 14
                        }
                    }

                    Slider {
                        Layout.fillWidth: true
                        value: OsdState.micVol
                        dimmed: OsdState.micMuted
                        onApplied: next => OsdState.setMic(next, true)
                    }

                    Text {
                        text: `${Math.round(OsdState.micVol * 100)}%`
                        color: Theme.colors.textMuted
                        font.family: Theme.font.ui
                        font.pixelSize: 10
                        Layout.preferredWidth: 30
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.withAlpha(Theme.colors.text, 0.07)
                }

                Text {
                    text: "Output"
                    color: Theme.colors.textMuted
                    font.family: Theme.font.ui
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: OsdState.sinks

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool current: OsdState.sink && modelData && OsdState.sink.id === modelData.id
                        width: ListView.view.width
                        height: 42
                        radius: 12
                        color: current ? Theme.withAlpha(Theme.colors.accent, 0.16) : (rowHover.containsMouse ? Theme.withAlpha(Theme.colors.text, 0.05) : "transparent")
                        border.width: current ? 1 : 0
                        border.color: Theme.withAlpha(Theme.colors.accent, 0.28)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 10
                            spacing: 8

                            Rectangle {
                                width: 28
                                height: 28
                                radius: 9
                                color: Theme.withAlpha(Theme.colors.accent, 0.14)

                                Text {
                                    anchors.centerIn: parent
                                    text: Theme.icons.volume
                                    color: Theme.colors.accent
                                    font.family: Theme.font.icon
                                    font.pixelSize: 13
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: OsdState.nodeLabel(modelData)
                                color: Theme.colors.text
                                font.family: Theme.font.ui
                                font.pixelSize: 12
                                font.weight: current ? Font.DemiBold : Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: current
                                text: "✓"
                                color: Theme.colors.accent
                                font.family: Theme.font.ui
                                font.pixelSize: 12
                                font.weight: Font.Bold
                            }
                        }

                        MouseArea {
                            id: rowHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                }
            }
        }
    }
}
