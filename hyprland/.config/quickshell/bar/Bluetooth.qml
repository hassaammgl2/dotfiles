import Quickshell
import Quickshell.Hyprland
import Quickshell.Bluetooth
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

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool powered: adapter && adapter.enabled
    readonly property int connectedCount: {
        let n = 0;
        for (const d of Bluetooth.devices.values) {
            if (d.connected)
                n++;
        }
        return n;
    }

    readonly property var deviceList: {
        const list = [...Bluetooth.devices.values];
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return b.connected - a.connected;
            if (a.paired !== b.paired)
                return b.paired - a.paired;
            const an = a.name || a.deviceName || "";
            const bn = b.name || b.deviceName || "";
            return an.localeCompare(bn);
        });
        return list;
    }

    visible: adapter !== null

    function labelOf(dev: var): string {
        return dev.name || dev.deviceName || dev.address || "device";
    }

    function statusOf(dev: var): string {
        if (dev.pairing)
            return "pairing…";
        if (dev.state === BluetoothDeviceState.Connecting)
            return "connecting…";
        if (dev.state === BluetoothDeviceState.Disconnecting)
            return "disconnecting…";
        if (dev.connected)
            return "connected";
        if (dev.paired)
            return "paired";
        return "available";
    }

    function openPop(): void {
        if (root.adapter) {
            if (!root.adapter.enabled)
                root.adapter.enabled = true;
            root.adapter.discovering = true;
        }
        pop.visible = true;
    }

    function closePop(): void {
        pop.visible = false;
        if (root.adapter)
            root.adapter.discovering = false;
    }

    BarButton {
        id: btn
        anchors.centerIn: parent
        icon: root.powered ? (root.connectedCount > 0 ? "󰂱" : "") : "󰂲"
        iconColor: root.powered ? Colors.foreground : Colors.color8
        active: pop.visible
        onClicked: event => {
            if (root.ignoreClick)
                return;
            if (pop.visible)
                root.closePop();
            else
                root.openPop();
        }
    }

    PopupWindow {
        id: pop

        visible: false
        color: "transparent"
        implicitWidth: 300
        implicitHeight: 420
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
                root.closePop();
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
                        color: Theme.withAlpha(root.powered ? Theme.colors.accent : Theme.colors.textMuted, 0.16)

                        Text {
                            anchors.centerIn: parent
                            text: root.powered ? (root.connectedCount > 0 ? "󰂱" : "") : "󰂲"
                            color: root.powered ? Theme.colors.accent : Theme.colors.textMuted
                            font.family: Theme.font.icon
                            font.pixelSize: 16
                        }
                    }

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: "Bluetooth"
                            color: Theme.colors.text
                            font.family: Theme.font.ui
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: root.powered ? (root.connectedCount > 0 ? `${root.connectedCount} connected` : (root.adapter && root.adapter.discovering ? "scanning…" : "on")) : "off"
                            color: Theme.colors.textMuted
                            font.family: Theme.font.ui
                            font.pixelSize: 10
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Toggle {
                        checked: root.powered
                        onClicked: {
                            if (!root.adapter)
                                return;
                            root.adapter.enabled = !root.adapter.enabled;
                            if (root.adapter.enabled)
                                root.adapter.discovering = true;
                        }
                    }
                }

                ListView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    visible: root.powered
                    model: root.deviceList

                    delegate: Rectangle {
                        required property var modelData
                        width: ListView.view.width
                        height: 50
                        radius: 12
                        color: modelData.connected ? Theme.withAlpha(Theme.colors.accent, 0.16) : (rowHover.containsMouse ? Theme.withAlpha(Theme.colors.text, 0.05) : "transparent")
                        border.width: modelData.connected ? 1 : 0
                        border.color: Theme.withAlpha(Theme.colors.accent, 0.28)

                        Behavior on color {
                            ColorAnimation {
                                duration: 140
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 12
                            spacing: 9

                            Rectangle {
                                width: 30
                                height: 30
                                radius: 10
                                color: Theme.withAlpha(Theme.colors.accent, 0.14)

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.connected ? "󰂱" : ""
                                    color: Theme.colors.accent
                                    font.family: Theme.font.icon
                                    font.pixelSize: 14
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    text: root.labelOf(modelData)
                                    color: Theme.colors.text
                                    font.family: Theme.font.ui
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Text {
                                    text: {
                                        const st = root.statusOf(modelData);
                                        if (modelData.batteryAvailable)
                                            return `${st}  ·  ${Math.round(modelData.battery <= 1 ? modelData.battery * 100 : modelData.battery)}%`;
                                        return st;
                                    }
                                    color: modelData.connected ? Theme.colors.accent : Theme.colors.textMuted
                                    font.family: Theme.font.ui
                                    font.pixelSize: 10
                                }
                            }

                            Text {
                                visible: modelData.connected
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
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: event => {
                                if (event.button === Qt.RightButton) {
                                    if (modelData.paired)
                                        modelData.forget();
                                    return;
                                }
                                if (modelData.connected)
                                    modelData.disconnect();
                                else if (modelData.paired)
                                    modelData.connect();
                                else
                                    modelData.pair();
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: parent.count === 0
                        text: root.adapter && root.adapter.discovering ? "scanning…" : "No devices"
                        color: Theme.colors.textMuted
                        font.family: Theme.font.ui
                        font.pixelSize: 11
                    }
                }

                Text {
                    visible: !root.powered
                    text: "Bluetooth is off"
                    color: Theme.colors.textMuted
                    font.family: Theme.font.ui
                    font.pixelSize: 12
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
}
