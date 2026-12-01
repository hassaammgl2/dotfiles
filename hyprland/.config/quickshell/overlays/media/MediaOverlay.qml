import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import qs.theme
import qs.state
import qs.components

Scope {
    id: root

    property var levels: []

    readonly property string cavaConf: `${Quickshell.env("HOME")}/.config/quickshell/data/cava-media.conf`

    Connections {
        target: OverlayState
        function onMediaChanged(): void {
            if (!OverlayState.media) {
                root.levels = [];
                root.tick = 0;
                root.maxLevel = 1;
            }
        }
    }

    property int tick: 0
    property real maxLevel: 1
    property int barCount: 24
    property real idlePhase: 0

    NumberAnimation on idlePhase {
        running: OverlayState.media
        loops: Animation.Infinite
        from: 0
        to: Math.PI * 2
        duration: 7000
    }

    Process {
        id: cavaProc
        running: OverlayState.media
        command: ["/usr/sbin/stdbuf", "-oL", "/usr/bin/cava", "-p", root.cavaConf]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                const parts = data.split(";");
                const next = [];
                let peak = 1;
                for (let i = 0; i < parts.length; i++) {
                    const n = parseInt(parts[i], 10);
                    if (isNaN(n))
                        continue;
                    const v = Math.max(0, Math.min(100, n));
                    next.push(v);
                    if (v > peak)
                        peak = v;
                }
                if (next.length) {
                    root.maxLevel = peak;
                    root.levels = next;
                    root.tick++;
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData
            visible: OverlayState.media
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            focusable: true
            aboveWindows: true

            property int current: 1
            readonly property var actions: [
                {
                    "id": "prev",
                    "name": "Previous",
                    "icon": "",
                    "tint": Colors.color6,
                    "ok": MediaState.ready && MediaState.player && MediaState.player.canGoPrevious
                },
                {
                    "id": "play",
                    "name": MediaState.playing ? "Pause" : "Play",
                    "icon": MediaState.playing ? "" : "",
                    "tint": Colors.accent,
                    "ok": MediaState.ready && MediaState.player && MediaState.player.canTogglePlaying
                },
                {
                    "id": "next",
                    "name": "Next",
                    "icon": "",
                    "tint": Colors.color3,
                    "ok": MediaState.ready && MediaState.player && MediaState.player.canGoNext
                },
                {
                    "id": "stop",
                    "name": "Stop",
                    "icon": "",
                    "tint": Colors.color1,
                    "ok": MediaState.ready && MediaState.player && MediaState.player.canControl
                },
                {
                    "id": "raise",
                    "name": "Open",
                    "icon": "",
                    "tint": Colors.foreground,
                    "ok": MediaState.ready && MediaState.player && MediaState.player.canRaise
                }
            ]
            readonly property var currentAction: win.actions[win.current]

            anchors {
                left: true
                right: true
                top: true
                bottom: true
            }

            onVisibleChanged: {
                if (visible)
                    current = 1;
            }

            function run(id: string): void {
                if (id === "prev")
                    MediaState.prev();
                else if (id === "play")
                    MediaState.toggle();
                else if (id === "next")
                    MediaState.next();
                else if (id === "stop")
                    MediaState.stop();
                else if (id === "raise")
                    MediaState.raise();
            }

            HyprlandFocusGrab {
                active: win.visible
                windows: [win]
                onCleared: OverlayState.close()
            }

            Shortcut {
                sequence: "Escape"
                enabled: win.visible
                onActivated: OverlayState.close()
            }

            Shortcut {
                sequence: "Left"
                enabled: win.visible
                onActivated: win.current = Math.max(0, win.current - 1)
            }

            Shortcut {
                sequence: "Right"
                enabled: win.visible
                onActivated: win.current = Math.min(win.actions.length - 1, win.current + 1)
            }

            Shortcut {
                sequence: "Space"
                enabled: win.visible
                onActivated: MediaState.toggle()
            }

            Shortcut {
                sequence: "Return"
                enabled: win.visible
                onActivated: win.run(win.currentAction.id)
            }

            Shortcut {
                sequence: "Enter"
                enabled: win.visible
                onActivated: win.run(win.currentAction.id)
            }

            Timer {
                interval: 1000
                repeat: true
                running: win.visible && MediaState.playing && MediaState.ready && MediaState.player && MediaState.player.positionSupported
                onTriggered: MediaState.player.positionChanged()
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Colors.background, 0.5)

                MouseArea {
                    anchors.fill: parent
                    onClicked: OverlayState.close()
                }
            }

            Item {
                id: vis
                anchors.fill: parent
                enabled: false

                Row {
                    id: cavaRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: parent.height * 0.72
                    spacing: 4

                    Repeater {
                        model: root.barCount

                        Item {
                            required property int index
                            width: Math.max(3, (cavaRow.width - Math.max(0, root.barCount - 1) * cavaRow.spacing) / Math.max(1, root.barCount))
                            height: cavaRow.height

                            readonly property real ratio: {
                                root.tick;
                                root.idlePhase;
                                const live = (root.levels[index] || 0) / Math.max(1, root.maxLevel);
                                if (root.levels.length > 0 && live > 0.03)
                                    return live;
                                return 0.14 + 0.18 * (0.5 + 0.5 * Math.sin(root.idlePhase + index * 0.55));
                            }

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(6, parent.height * 0.88 * parent.ratio)
                                radius: 4
                                color: Qt.alpha(index % 2 === 0 ? Colors.accent : Colors.secondary, 0.22 + 0.55 * parent.ratio)
                            }
                        }
                    }
                }
            }

            Column {
                anchors.centerIn: parent
                spacing: 28
                opacity: win.visible ? 1 : 0
                scale: win.visible ? 1 : 0.94
                transform: Translate {
                    y: win.visible ? 0 : 12

                    Behavior on y {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 160
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 152
                    height: 152

                    Rectangle {
                        anchors.fill: parent
                        radius: 38
                        color: Theme.withAlpha(Colors.accent, 0.1)
                    }

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 30
                        color: Theme.withAlpha(Colors.background, 0.6)
                        border.width: 1
                        border.color: Theme.withAlpha(Colors.foreground, 0.14)

                        Image {
                            anchors.fill: parent
                            source: MediaState.art
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            visible: MediaState.art.length > 0
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: MediaState.art.length === 0
                            text: ""
                            color: Colors.color8
                            font.family: Theme.font.icon
                            font.pixelSize: 40
                        }
                    }
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 4

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "NOW PLAYING" + (MediaState.identity.length ? `  ·  ${MediaState.identity.toUpperCase()}` : "")
                        color: Colors.accent
                        font.family: Theme.font.ui
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.4
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 560
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        text: MediaState.title
                        color: Colors.foreground
                        font.family: Theme.font.ui
                        font.pixelSize: 26
                        font.weight: Font.DemiBold
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 560
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignHCenter
                        visible: MediaState.artist.length > 0
                        text: MediaState.artist
                        color: Colors.color8
                        font.family: Theme.font.ui
                        font.pixelSize: 13
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    implicitWidth: actionLabel.implicitWidth + 24
                    implicitHeight: 26
                    radius: 13
                    color: Theme.withAlpha(Colors.foreground, 0.08)

                    Text {
                        id: actionLabel
                        anchors.centerIn: parent
                        text: win.currentAction.name
                        color: Theme.colors.textSecondary
                        font.family: Theme.font.ui
                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 18

                    Repeater {
                        model: win.actions

                        Item {
                            required property var modelData
                            required property int index
                            width: 88
                            height: 88

                            Rectangle {
                                anchors.centerIn: parent
                                width: win.current === index ? 84 : 72
                                height: width
                                radius: width / 2
                                opacity: modelData.ok ? 1 : 0.35
                                color: Qt.alpha(modelData.tint, win.current === index ? 0.34 : 0.12)
                                border.width: win.current === index ? 2 : 1
                                border.color: Qt.alpha(modelData.tint, win.current === index ? 0.9 : 0.22)

                                Behavior on width {
                                    NumberAnimation {
                                        duration: 120
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    color: modelData.tint
                                    font.family: Theme.font.icon
                                    font.pixelSize: win.current === index ? 26 : 20
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: win.current = index
                                onClicked: win.run(modelData.id)
                            }
                        }
                    }
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    visible: MediaState.ready && MediaState.length > 0
                    width: 420

                    Slider {
                        width: parent.width
                        value: MediaState.progress
                        onApplied: next => MediaState.seekRatio(next)
                    }

                    Row {
                        width: parent.width

                        Text {
                            text: MediaState.fmt(MediaState.position)
                            color: Colors.color8
                            font.family: Theme.font.ui
                            font.pixelSize: 11
                        }

                        Item {
                            width: parent.width - 80
                            height: 1
                        }

                        Text {
                            text: MediaState.fmt(MediaState.length)
                            color: Colors.color8
                            font.family: Theme.font.ui
                            font.pixelSize: 11
                        }
                    }
                }
            }
        }
    }
}
