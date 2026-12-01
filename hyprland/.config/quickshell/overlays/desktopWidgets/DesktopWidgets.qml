import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import qs.theme
import qs.state
import qs.bar

Scope {
    id: root

    readonly property real cpuPct: Host.cpuPct
    readonly property real memPct: Host.memPct
    readonly property real diskPct: Host.diskPct
    readonly property string diskLabel: Host.diskLabel
    readonly property string uptimeLabel: Host.uptimeLabel

    readonly property var bat: UPower.displayDevice
    readonly property bool batReady: bat && bat.ready && bat.isLaptopBattery
    readonly property int batPct: {
        if (!batReady)
            return 0;
        const p = bat.percentage;
        return p <= 1 ? Math.round(p * 100) : Math.round(p);
    }
    readonly property bool batCharging: batReady && bat.state === UPowerDeviceState.Charging

    // Material You palette derived from the wallust scheme.
    readonly property color m3Surface: Theme.withAlpha(Theme.mix(Theme.colors.background, Theme.colors.text, 0.055), 0.72)
    readonly property color m3SurfaceHigh: Theme.withAlpha(Theme.mix(Theme.colors.background, Theme.colors.text, 0.12), 0.78)
    readonly property color m3PrimaryContainer: Theme.withAlpha(Theme.mix(Theme.colors.background, Colors.color12, 0.64), 0.8)
    readonly property color m3SecondaryContainer: Theme.withAlpha(Theme.mix(Theme.colors.background, Colors.color6, 0.44), 0.8)
    readonly property color m3TertiaryContainer: Theme.withAlpha(Theme.mix(Theme.colors.background, Colors.color2, 0.52), 0.8)
    readonly property color m3OnContainer: Colors.foreground
    readonly property color m3OnContainerMuted: Theme.withAlpha(Colors.foreground, 0.7)
    readonly property color m3Outline: Theme.withAlpha(Colors.foreground, 0.1)

    function greetingFor(d: date): string {
        const h = d.getHours();
        if (h < 5)
            return "Late night";
        if (h < 12)
            return "Good morning";
        if (h < 17)
            return "Good afternoon";
        if (h < 21)
            return "Good evening";
        return "Good night";
    }

    function dayPhaseIcon(d: date): string {
        const h = d.getHours();
        return h >= 7 && h < 19 ? "󰖨" : "󰖔";
    }

    function hour12(d: date): int {
        const h = d.getHours() % 12;
        return h === 0 ? 12 : h;
    }

    function minute2(d: date): string {
        const m = d.getMinutes();
        return m < 10 ? `0${m}` : String(m);
    }

    function shortUptime(): string {
        const text = root.uptimeLabel.replace(/^UP /i, "").toLowerCase().split(",")[0];
        return text.length > 0 ? text : "just booted";
    }

    function bubbleText(d: date): string {
        if (MediaState.ready && MediaState.playing)
            return "♪ listening…";
        if (root.cpuPct >= 85)
            return "cpu going brrr";
        return root.greetingFor(d);
    }

    function batteryColor(): color {
        if (!root.batReady)
            return Colors.color8;
        if (root.batCharging)
            return Colors.color2;
        if (root.batPct <= 15)
            return Colors.color1;
        if (root.batPct <= 35)
            return Colors.color3;
        return Colors.color2;
    }

    SystemClock {
        id: liveClock
        precision: SystemClock.Seconds
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            screen: modelData
            visible: WidgetState.enabled
            color: "transparent"
            exclusiveZone: 0
            exclusionMode: ExclusionMode.Ignore
            focusable: false
            aboveWindows: false
            WlrLayershell.namespace: "quickshell-widgets"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property bool topSide: WidgetState.corner.indexOf("top") === 0
            readonly property bool leftSide: WidgetState.corner.indexOf("left") >= 0
            readonly property real s: Math.max(0.75, Math.min(1.35, WidgetState.scale))
            readonly property int cardW: Math.round(248 * s)
            readonly property int cardRadius: Math.round(30 * s)
            readonly property int cardPad: Math.round(16 * s)

            anchors {
                left: leftSide
                right: !leftSide
                top: topSide
                bottom: !topSide
            }

            margins {
                left: leftSide ? 24 : 0
                right: leftSide ? 0 : 24
                top: topSide ? 24 : 0
                bottom: topSide ? 0 : 24
            }

            implicitWidth: Math.max(shell.implicitWidth, 1)
            implicitHeight: Math.max(shell.implicitHeight, 1)

            // Big rounded Material card with elevation, hover state layer and
            // a proper Android ripple on click.
            component M3Card: Item {
                id: card

                default property alias content: body.data
                property color cardColor: root.m3Surface
                property bool catchClicks: true
                property int stagger: 0
                property int minCardHeight: 0

                signal hideRequested
                signal activated

                readonly property bool hovered: hoverHandler.hovered
                readonly property int radius: win.cardRadius
                readonly property int pad: win.cardPad
                property bool pressed: false
                property real reveal: 0
                property bool ready: false

                width: win.cardW
                implicitHeight: Math.max(minCardHeight, body.implicitHeight + pad * 2)
                opacity: reveal
                scale: (0.96 + 0.04 * reveal) * (pressed ? 0.982 : (hovered ? 1.012 : 1))
                z: hovered ? 5 : 1

                transform: Translate {
                    y: (card.hovered && !card.pressed) ? -Math.round(3 * win.s) : 0

                    Behavior on y {
                        NumberAnimation {
                            duration: 180
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                ClippingRectangle {
                    id: surface

                    anchors.fill: parent
                    radius: card.radius
                    color: card.cardColor
                    border.width: 1
                    border.color: Theme.withAlpha(Colors.foreground, 0.08)

                    // tonal elevation wash
                    Rectangle {
                        anchors.fill: parent
                        radius: card.radius
                        gradient: Gradient {
                            GradientStop {
                                position: 0
                                color: Qt.rgba(1, 1, 1, 0.045)
                            }
                            GradientStop {
                                position: 0.5
                                color: "transparent"
                            }
                            GradientStop {
                                position: 1
                                color: Qt.rgba(0, 0, 0, 0.07)
                            }
                        }
                    }

                    // material state layer under content
                    Rectangle {
                        anchors.fill: parent
                        radius: card.radius
                        color: card.hovered ? Qt.rgba(1, 1, 1, 0.045) : "transparent"
                        z: 3

                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                    }

                    // ripple, clipped by the card
                    Rectangle {
                        id: ripple
                        width: Math.max(card.width, card.height) * 1.9
                        height: width
                        radius: width / 2
                        color: Qt.rgba(1, 1, 1, 0.16)
                        opacity: 0
                        scale: 0
                        visible: opacity > 0
                        z: 60
                    }

                    Column {
                        id: body
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: card.pad
                        spacing: Math.round(9 * win.s)
                        z: 5
                    }
                }

                HoverHandler {
                    id: hoverHandler
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: card.catchClicks
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    z: 70

                    onPressed: event => {
                        card.pressed = true;
                        ripple.x = event.x - ripple.width / 2;
                        ripple.y = event.y - ripple.height / 2;
                        rippleAnim.restart();
                    }

                    onReleased: card.pressed = false
                    onCanceled: card.pressed = false

                    onClicked: event => {
                        if (event.button === Qt.RightButton)
                            card.hideRequested();
                        else
                            card.activated();
                    }
                }

                ParallelAnimation {
                    id: rippleAnim

                    NumberAnimation {
                        target: ripple
                        property: "scale"
                        from: 0
                        to: 1
                        duration: 480
                        easing.type: Easing.OutCubic
                    }

                    NumberAnimation {
                        target: ripple
                        property: "opacity"
                        from: 0.5
                        to: 0
                        duration: 480
                        easing.type: Easing.OutCubic
                    }
                }

                SequentialAnimation {
                    id: intro

                    PauseAnimation {
                        duration: card.stagger
                    }

                    NumberAnimation {
                        target: card
                        property: "reveal"
                        from: 0
                        to: 1
                        duration: 300
                        easing.type: Easing.OutCubic
                    }
                }

                function replay(): void {
                    intro.restart();
                }

                onVisibleChanged: {
                    if (visible && ready)
                        replay();
                }

                Component.onCompleted: {
                    ready = true;
                    if (win.visible)
                        replay();
                }

                Connections {
                    target: win

                    function onVisibleChanged() {
                        if (win.visible)
                            card.replay();
                    }
                }
            }

            component M3Pill: Rectangle {
                id: pill

                property string icon: ""
                property string text: ""
                property color tint: root.m3OnContainerMuted
                property color fill: Qt.rgba(1, 1, 1, 0.12)

                implicitWidth: pillRow.implicitWidth + Math.round(18 * win.s)
                implicitHeight: Math.round(22 * win.s)
                radius: height / 2
                color: fill

                Row {
                    id: pillRow
                    anchors.centerIn: parent
                    spacing: Math.round(4 * win.s)

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: pill.icon.length > 0
                        text: pill.icon
                        color: pill.tint
                        font.family: Theme.font.icon
                        font.pixelSize: Math.round(9.5 * win.s)
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: pill.text
                        color: pill.tint
                        font.family: Theme.font.ui
                        font.pixelSize: Math.round(9 * win.s)
                        font.weight: Font.Medium
                    }
                }
            }

            // Material list row with a pill progress indicator.
            component StatRow: RowLayout {
                id: stat

                property string icon: ""
                property string label: ""
                property string value: ""
                property real pct: 0
                property color tint: Colors.accent

                spacing: Math.round(10 * win.s)

                Rectangle {
                    Layout.preferredWidth: Math.round(32 * win.s)
                    Layout.preferredHeight: Math.round(32 * win.s)
                    radius: Math.round(10 * win.s)
                    color: Theme.withAlpha(stat.tint, 0.16)

                    Text {
                        anchors.centerIn: parent
                        text: stat.icon
                        color: stat.tint
                        font.family: Theme.font.icon
                        font.pixelSize: Math.round(14 * win.s)
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(4 * win.s)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * win.s)

                        Text {
                            Layout.fillWidth: true
                            text: stat.label
                            color: Colors.color8
                            font.family: Theme.font.ui
                            font.pixelSize: Math.round(10 * win.s)
                            font.weight: Font.Medium
                        }

                        Text {
                            text: stat.value
                            color: Colors.foreground
                            font.family: Theme.font.ui
                            font.pixelSize: Math.round(11 * win.s)
                            font.weight: Font.DemiBold
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(6 * win.s)
                        radius: height / 2
                        color: Qt.rgba(1, 1, 1, 0.08)

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(100, stat.pct)) / 100
                            height: parent.height
                            radius: height / 2
                            color: stat.tint

                            Behavior on width {
                                NumberAnimation {
                                    duration: 480
                                    easing.type: Easing.OutCubic
                                }
                            }
                        }
                    }
                }
            }

            component RoundButton: Item {
                id: btn

                property string glyph: ""
                property bool primary: false
                property bool subtle: false
                property real diameter: Math.round(30 * win.s)

                signal clicked

                width: diameter
                height: diameter
                scale: area.pressed ? 0.9 : (area.containsMouse ? 1.08 : 1)

                Behavior on scale {
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: btn.primary ? Colors.accent : btn.subtle ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(1, 1, 1, 0.12)

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: btn.glyph
                    color: btn.primary ? Theme.colors.onAccent : Colors.foreground
                    font.family: Theme.font.icon
                    font.pixelSize: Math.round((btn.primary ? 17 : 15) * win.s)
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: btn.clicked()
                }
            }

            Item {
                id: shell
                implicitWidth: row.implicitWidth
                implicitHeight: row.implicitHeight

                RowLayout {
                    id: row
                    anchors.left: parent.left
                    anchors.top: parent.top
                    spacing: Math.round(12 * win.s)
                    layoutDirection: win.leftSide ? Qt.LeftToRight : Qt.RightToLeft

                    Column {
                        Layout.alignment: win.topSide ? Qt.AlignTop : Qt.AlignBottom
                        spacing: Math.round(12 * win.s)

                        // ── clock ─────────────────────────────────────
                        M3Card {
                            visible: WidgetState.showClock
                            stagger: 0
                            cardColor: root.m3PrimaryContainer
                            minCardHeight: Math.round(158 * win.s)
                            onHideRequested: WidgetState.showClock = false
                            onActivated: OverlayState.toggleDashboard()

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(6 * win.s)

                                Text {
                                    Layout.fillWidth: true
                                    text: root.greetingFor(liveClock.date)
                                    color: root.m3OnContainerMuted
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(10.5 * win.s)
                                    font.weight: Font.Medium
                                }

                                Text {
                                    text: root.dayPhaseIcon(liveClock.date)
                                    color: root.m3OnContainerMuted
                                    font.family: Theme.font.icon
                                    font.pixelSize: Math.round(13 * win.s)
                                }
                            }

                            Item {
                                width: parent.width
                                implicitHeight: timeText.implicitHeight

                                Text {
                                    id: timeText

                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    text: root.hour12(liveClock.date) + ":" + root.minute2(liveClock.date)
                                    color: root.m3OnContainer
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(54 * win.s)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: -2
                                }

                                Text {
                                    anchors.left: timeText.right
                                    anchors.leftMargin: Math.round(6 * win.s)
                                    anchors.baseline: timeText.baseline
                                    text: Qt.formatDateTime(liveClock.date, "AP")
                                    color: root.m3OnContainerMuted
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(12 * win.s)
                                    font.weight: Font.Medium
                                }
                            }

                            Text {
                                width: parent.width
                                text: Qt.formatDateTime(liveClock.date, "dddd, d MMMM")
                                color: root.m3OnContainerMuted
                                font.family: Theme.font.ui
                                font.pixelSize: Math.round(11.5 * win.s)
                                font.weight: Font.Medium
                            }

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(6 * win.s)

                                M3Pill {
                                    icon: "󰔟"
                                    text: root.shortUptime() + " up"
                                    tint: root.m3OnContainer
                                }

                                M3Pill {
                                    visible: root.batReady
                                    icon: root.batCharging ? "󰂄" : "󰁹"
                                    text: root.batPct + "%"
                                    tint: root.m3OnContainer
                                }

                                Item {
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // ── calendar ──────────────────────────────────
                        M3Card {
                            visible: WidgetState.showCalendar
                            stagger: 55
                            cardColor: root.m3SecondaryContainer
                            minCardHeight: Math.round(150 * win.s)
                            onHideRequested: WidgetState.showCalendar = false

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(10 * win.s)

                                Text {
                                    text: Qt.formatDateTime(liveClock.date, "d")
                                    color: root.m3OnContainer
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(40 * win.s)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: -1.5
                                }

                                ColumnLayout {
                                    spacing: Math.round(1 * win.s)

                                    Text {
                                        text: Qt.formatDateTime(liveClock.date, "MMMM")
                                        color: root.m3OnContainer
                                        font.family: Theme.font.ui
                                        font.pixelSize: Math.round(12 * win.s)
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        text: Qt.formatDateTime(liveClock.date, "dddd")
                                        color: root.m3OnContainerMuted
                                        font.family: Theme.font.ui
                                        font.pixelSize: Math.round(9.5 * win.s)
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                RowLayout {
                                    spacing: Math.round(6 * win.s)

                                    Text {
                                        text: Qt.formatDateTime(liveClock.date, "yyyy")
                                        color: root.m3OnContainerMuted
                                        font.family: Theme.font.ui
                                        font.pixelSize: Math.round(9 * win.s)
                                    }

                                    Text {
                                        text: Theme.icons.calendar
                                        color: root.m3OnContainerMuted
                                        font.family: Theme.font.icon
                                        font.pixelSize: Math.round(14 * win.s)
                                    }
                                }
                            }

                            Row {
                                id: weekRow
                                width: parent.width
                                spacing: Math.round(3 * win.s)

                                Repeater {
                                    model: 7

                                    Item {
                                        id: dayCell

                                        required property int index

                                        readonly property date day: {
                                            const d = new Date(liveClock.date.getTime());
                                            const dow = (d.getDay() + 6) % 7;
                                            d.setDate(d.getDate() - dow + index);
                                            return d;
                                        }
                                        readonly property bool isToday: Qt.formatDate(day, "yyyy-MM-dd") === Qt.formatDate(liveClock.date, "yyyy-MM-dd")

                                        width: Math.floor((weekRow.width - weekRow.spacing * 6) / 7)
                                        height: Math.round(48 * win.s)

                                        Text {
                                            anchors.top: parent.top
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: Qt.formatDate(dayCell.day, "ddd").slice(0, 2)
                                            color: dayCell.isToday ? root.m3OnContainer : root.m3OnContainerMuted
                                            font.family: Theme.font.ui
                                            font.pixelSize: Math.round(8 * win.s)
                                            font.weight: Font.Medium
                                        }

                                        Rectangle {
                                            id: dayCircle

                                            anchors.bottom: parent.bottom
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            width: Math.min(parent.width, Math.round(29 * win.s))
                                            height: width
                                            radius: width / 2
                                            color: dayCell.isToday ? Colors.accent : Qt.rgba(1, 1, 1, 0.08)

                                            Text {
                                                anchors.centerIn: parent
                                                text: Qt.formatDate(dayCell.day, "d")
                                                color: dayCell.isToday ? Theme.colors.onAccent : root.m3OnContainer
                                                font.family: Theme.font.ui
                                                font.pixelSize: Math.round(11 * win.s)
                                                font.weight: dayCell.isToday ? Font.Bold : Font.Medium
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // ── stats ─────────────────────────────────────
                        M3Card {
                            visible: WidgetState.showStats
                            stagger: 110
                            cardColor: root.m3Surface
                            onHideRequested: WidgetState.showStats = false
                            onActivated: OverlayState.toggleDashboard()

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(7 * win.s)

                                Text {
                                    text: "System"
                                    color: Colors.foreground
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(13 * win.s)
                                    font.weight: Font.DemiBold
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                M3Pill {
                                    visible: root.batReady
                                    icon: root.batCharging ? "󰂄" : "󰁹"
                                    text: root.batPct + "%"
                                    tint: Colors.foreground
                                    fill: Theme.withAlpha(root.batteryColor(), 0.16)
                                }
                            }

                            StatRow {
                                width: parent.width
                                icon: "󰍛"
                                label: "CPU"
                                value: Math.round(root.cpuPct) + "%"
                                pct: root.cpuPct
                                tint: Colors.accent
                            }

                            StatRow {
                                width: parent.width
                                icon: "󰒍"
                                label: "Memory"
                                value: Math.round(root.memPct) + "%"
                                pct: root.memPct
                                tint: Colors.color6
                            }

                            StatRow {
                                width: parent.width
                                icon: "󰋊"
                                label: "Storage"
                                value: Math.round(root.diskPct) + "%"
                                pct: root.diskPct
                                tint: Colors.color2
                            }
                        }

                        // ── media ─────────────────────────────────────
                        M3Card {
                            visible: WidgetState.showMedia && MediaState.ready
                            stagger: 165
                            catchClicks: false
                            cardColor: root.m3TertiaryContainer
                            minCardHeight: Math.round(150 * win.s)

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(12 * win.s)

                                ClippingRectangle {
                                    Layout.preferredWidth: Math.round(64 * win.s)
                                    Layout.preferredHeight: Math.round(64 * win.s)
                                    radius: Math.round(18 * win.s)
                                    color: Qt.rgba(0, 0, 0, 0.22)

                                    Image {
                                        anchors.fill: parent
                                        source: MediaState.art
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        visible: MediaState.art.length > 0
                                    }

                                    Mascot {
                                        anchors.centerIn: parent
                                        visible: MediaState.art.length === 0
                                        fileName: "media.gif"
                                        maxH: Math.round(52 * win.s)
                                        playing: MediaState.playing && WidgetState.enabled
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: Math.round(2 * win.s)

                                    Text {
                                        Layout.fillWidth: true
                                        text: MediaState.title
                                        elide: Text.ElideRight
                                        color: root.m3OnContainer
                                        font.family: Theme.font.ui
                                        font.pixelSize: Math.round(13 * win.s)
                                        font.weight: Font.DemiBold
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: MediaState.artist.length > 0 ? MediaState.artist : "now playing"
                                        elide: Text.ElideRight
                                        color: root.m3OnContainerMuted
                                        font.family: Theme.font.ui
                                        font.pixelSize: Math.round(10 * win.s)
                                    }
                                }

                                RoundButton {
                                    Layout.alignment: Qt.AlignTop
                                    glyph: "󰅖"
                                    subtle: true
                                    diameter: Math.round(24 * win.s)
                                    onClicked: WidgetState.showMedia = false
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(6 * win.s)
                                visible: MediaState.length > 0

                                Text {
                                    text: MediaState.fmt(MediaState.position)
                                    color: root.m3OnContainerMuted
                                    font.family: Theme.font.mono
                                    font.pixelSize: Math.round(8 * win.s)
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: Math.round(4 * win.s)
                                    radius: height / 2
                                    color: Qt.rgba(1, 1, 1, 0.16)

                                    Rectangle {
                                        width: parent.width * Math.max(0, Math.min(1, MediaState.progress))
                                        height: parent.height
                                        radius: height / 2
                                        color: Colors.accent

                                        Behavior on width {
                                            NumberAnimation {
                                                duration: 240
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }
                                }

                                Text {
                                    text: MediaState.fmt(MediaState.length)
                                    color: root.m3OnContainerMuted
                                    font.family: Theme.font.mono
                                    font.pixelSize: Math.round(8 * win.s)
                                }
                            }

                            RowLayout {
                                width: parent.width
                                spacing: Math.round(10 * win.s)

                                Item {
                                    Layout.fillWidth: true
                                }

                                RoundButton {
                                    glyph: "󰒮"
                                    onClicked: MediaState.prev()
                                }

                                RoundButton {
                                    glyph: MediaState.playing ? "󰏤" : "󰐊"
                                    primary: true
                                    diameter: Math.round(38 * win.s)
                                    onClicked: MediaState.toggle()
                                }

                                RoundButton {
                                    glyph: "󰒭"
                                    onClicked: MediaState.next()
                                }

                                Item {
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }

                    // ── mascot + speech bubble ────────────────────────
                    Column {
                        visible: WidgetState.showMascot
                        Layout.alignment: win.topSide ? Qt.AlignTop : Qt.AlignBottom
                        spacing: Math.round(8 * win.s)

                        Item {
                            id: bubbleWrap

                            visible: WidgetState.showGreeting
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: bubble.width
                            height: bubble.height + Math.round(6 * win.s)

                            property real bob: 0

                            transform: Translate {
                                y: bubbleWrap.bob
                            }

                            SequentialAnimation on bob {
                                loops: Animation.Infinite
                                running: WidgetState.showMascot && win.visible

                                NumberAnimation {
                                    from: 0
                                    to: -Math.round(3 * win.s)
                                    duration: 2400
                                    easing.type: Easing.InOutSine
                                }

                                NumberAnimation {
                                    from: -Math.round(3 * win.s)
                                    to: 0
                                    duration: 2400
                                    easing.type: Easing.InOutSine
                                }
                            }

                            Rectangle {
                                width: Math.round(11 * win.s)
                                height: width
                                radius: Math.round(2 * win.s)
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: -Math.round(2 * win.s)
                                rotation: 45
                                color: root.m3SurfaceHigh
                                z: 0
                            }

                            Rectangle {
                                id: bubble

                                anchors.top: parent.top
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: Math.min(win.cardW - Math.round(20 * win.s), bubbleTxt.implicitWidth + Math.round(22 * win.s))
                                height: bubbleTxt.implicitHeight + Math.round(15 * win.s)
                                radius: Math.round(16 * win.s)
                                color: root.m3SurfaceHigh
                                z: 1

                                Text {
                                    id: bubbleTxt
                                    anchors.centerIn: parent
                                    text: root.bubbleText(liveClock.date)
                                    color: Colors.foreground
                                    font.family: Theme.font.ui
                                    font.pixelSize: Math.round(10.5 * win.s)
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        Item {
                            id: mascotWrap

                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.max(mascot.implicitWidth, Math.round(132 * win.s))
                            height: Math.max(mascot.implicitHeight, Math.round(102 * win.s))

                            property real bob: 0

                            transform: Translate {
                                y: mascotWrap.bob
                            }

                            SequentialAnimation on bob {
                                loops: Animation.Infinite
                                running: WidgetState.showMascot && win.visible

                                NumberAnimation {
                                    from: 0
                                    to: -Math.round(4 * win.s)
                                    duration: 3000
                                    easing.type: Easing.InOutSine
                                }

                                NumberAnimation {
                                    from: -Math.round(4 * win.s)
                                    to: 0
                                    duration: 3000
                                    easing.type: Easing.InOutSine
                                }
                            }

                            Mascot {
                                id: mascot
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                fileName: WidgetState.character
                                maxH: Math.round(170 * win.s)
                                playing: WidgetState.enabled && win.visible
                                scale: mascotArea.containsMouse ? 1.04 : 1

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: 220
                                        easing.type: Easing.OutBack
                                    }
                                }
                            }

                            MouseArea {
                                id: mascotArea
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor

                                onClicked: event => {
                                    if (event.button === Qt.RightButton) {
                                        WidgetState.showMascot = false;
                                        return;
                                    }
                                    if (event.button === Qt.MiddleButton) {
                                        WidgetState.cycleCorner();
                                        return;
                                    }
                                    WidgetState.cycleCharacter();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "widgets"

        function toggle(): void {
            WidgetState.toggle();
        }

        function show(): void {
            WidgetState.enabled = true;
        }

        function hide(): void {
            WidgetState.enabled = false;
        }

        function cycle(): void {
            WidgetState.cycleCharacter();
        }

        function corner(): void {
            WidgetState.cycleCorner();
        }

        function clock(): void {
            WidgetState.showClock = !WidgetState.showClock;
        }

        function calendar(): void {
            WidgetState.showCalendar = !WidgetState.showCalendar;
        }

        function stats(): void {
            WidgetState.showStats = !WidgetState.showStats;
        }

        function media(): void {
            WidgetState.showMedia = !WidgetState.showMedia;
        }

        function mascot(): void {
            WidgetState.showMascot = !WidgetState.showMascot;
        }

        function greeting(): void {
            WidgetState.showGreeting = !WidgetState.showGreeting;
        }

        function reset(): void {
            WidgetState.resetAll();
        }
    }
}
