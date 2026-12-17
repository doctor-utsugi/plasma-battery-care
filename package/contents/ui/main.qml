import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string helper: "$HOME/.local/bin/battery-care"
    property var info: ({})
    property bool askingPause: false

    readonly property int capacity: info.capacity ?? 0
    readonly property bool pluggedIn: info.acOnline === true
    readonly property color levelColor: capacity <= 15 ? Kirigami.Theme.negativeTextColor
        : capacity <= 30 ? Kirigami.Theme.neutralTextColor
        : Kirigami.Theme.positiveTextColor
    readonly property string batteryIcon: {
        const level = String(Math.min(100, Math.round(capacity / 10) * 10)).padStart(3, "0");
        return "battery-" + level + (pluggedIn ? "-charging" : "");
    }

    function run(args) {
        exec.connectSource(helper + " " + args);
    }

    function refresh() {
        run("status");
    }

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";
        const h = Math.floor(seconds / 3600);
        const m = Math.round((seconds % 3600) / 60);
        return h > 0 ? i18n("%1 h %2 min", h, m) : i18n("%1 min", m);
    }

    function statusText() {
        switch (info.status) {
        case "Charging": {
            const t = duration(info.timeToFull);
            return t ? i18n("Charging, full in %1", t) : i18n("Charging");
        }
        case "Discharging": {
            if (pluggedIn && info.protected && capacity > info.threshold)
                return i18n("Plugged in, running on battery down to %1%", info.threshold);
            const t = duration(info.timeToEmpty);
            return t ? i18n("%1 left", t) : i18n("On battery");
        }
        case "Full":
            return i18n("Fully charged");
        case "Not charging":
            return info.protected ? i18n("Plugged in, held at %1%", info.threshold) : i18n("Plugged in, not charging");
        default:
            return info.status ?? "";
        }
    }

    function protectionText() {
        if (info.protected)
            return i18n("Charging stops at %1%", info.threshold);
        if (info.pausedUntil === "forever")
            return i18n("Off, charges to 100%");
        if (typeof info.pausedUntil === "number") {
            const when = new Date(info.pausedUntil * 1000).toLocaleString(Qt.locale(), "ddd d MMM, HH:mm");
            return i18n("Off until %1, then back on", when);
        }
        return i18n("Off, charges to 100%");
    }

    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 10
    preferredRepresentation: compactRepresentation

    Plasmoid.icon: batteryIcon
    toolTipMainText: i18n("Battery %1%", capacity)
    toolTipSubText: statusText() + "\n" + i18n("Protection: %1", protectionText())

    onExpandedChanged: {
        if (expanded)
            refresh();
        else
            askingPause = false;
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source.endsWith(" status")) {
                try {
                    root.info = JSON.parse(data.stdout);
                } catch (e) {
                    console.warn("battery-care: bad status output", data.stdout, data.stderr);
                }
            } else {
                if (data["exit code"] !== 0)
                    console.warn("battery-care:", source, data.stderr);
                root.refresh();
            }
        }
    }

    Timer {
        interval: root.expanded ? 2000 : 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    compactRepresentation: MouseArea {
        id: compact
        Layout.minimumWidth: battery.width + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        // Drawn on an 36x18 grid scaled by k, so it matches the tray icons' height.
        Item {
            id: battery
            readonly property real k: height / 18
            readonly property color fg: Kirigami.Theme.textColor
            readonly property color bg: Kirigami.Theme.backgroundColor
            readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(bg) === Kirigami.ColorUtils.Dark
            readonly property bool warn: root.capacity <= 20
            readonly property color fill: root.capacity <= 10 ? Kirigami.Theme.negativeTextColor
                : warn ? Kirigami.Theme.neutralTextColor : fg
            readonly property color ink: warn ? "#202326" : bg
            readonly property real innerW: 27.5 * k
            readonly property bool charging: root.info.status === "Charging"

            anchors.centerIn: parent
            height: Math.round(Math.min(compact.height, Kirigami.Units.iconSizes.smallMedium) * 18 / 22)
            width: Math.round(36 * k)

            FontMetrics {
                id: metrics
                font: label.font
            }

            Rectangle {
                x: 0.75 * battery.k
                y: 1.75 * battery.k
                width: 31.5 * battery.k
                height: 14.5 * battery.k
                radius: 4 * battery.k
                color: Qt.rgba(battery.fg.r, battery.fg.g, battery.fg.b, battery.dark ? 0.22 : 0.16)
            }

            Rectangle {
                visible: !root.pluggedIn
                x: 33 * battery.k
                y: 6.5 * battery.k
                width: 2.25 * battery.k
                height: 5 * battery.k
                radius: 1.1 * battery.k
                color: Qt.rgba(battery.fg.r, battery.fg.g, battery.fg.b, battery.dark ? 0.35 : 0.3)
            }

            Item {
                id: inner
                x: 2.75 * battery.k
                y: 3.75 * battery.k
                width: battery.innerW
                height: 10.5 * battery.k

                Text {
                    id: label
                    x: 13.75 * battery.k - width / 2
                    y: (12.4 - 3.75) * battery.k - metrics.ascent
                    text: root.capacity + "%"
                    color: battery.fg
                    font.bold: true
                    font.pixelSize: Math.round(9.5 * battery.k)
                    font.letterSpacing: -0.2 * battery.k
                }

                Rectangle {
                    id: limitMark
                    visible: root.info.protected === true
                    x: inner.width * (root.info.threshold ?? 80) / 100 - width
                    width: Math.max(1, Math.round(battery.k))
                    height: inner.height
                    color: battery.fg
                    opacity: 0.45
                }

                Rectangle {
                    id: level
                    width: inner.width * Math.max(0, Math.min(100, root.capacity)) / 100
                    height: inner.height
                    radius: 2.25 * battery.k
                    color: battery.fill
                }

                Item {
                    width: level.width
                    height: inner.height
                    clip: true

                    Text {
                        x: label.x
                        y: label.y
                        text: label.text
                        color: battery.ink
                        font: label.font
                    }

                    Rectangle {
                        visible: limitMark.visible
                        x: limitMark.x
                        width: limitMark.width
                        height: inner.height
                        color: battery.ink
                        opacity: 0.75
                    }
                }
            }

            Shape {
                id: bolt
                visible: root.pluggedIn
                x: 29.3 * battery.k
                y: 3.5 * battery.k
                width: 7 * battery.k
                height: 11 * battery.k
                preferredRendererType: Shape.CurveRenderer

                component BoltPath: ShapePath {
                    scale: Qt.size(battery.k, battery.k)
                    joinStyle: ShapePath.RoundJoin
                    fillColor: battery.charging ? battery.fg : battery.bg
                    startX: 4.2; startY: 0
                    PathLine { x: 0; y: 6.3 }
                    PathLine { x: 3; y: 6.3 }
                    PathLine { x: 2.4; y: 11 }
                    PathLine { x: 7; y: 4.5 }
                    PathLine { x: 4; y: 4.5 }
                    PathLine { x: 4.2; y: 0 }
                }

                BoltPath {
                    strokeColor: battery.bg
                    strokeWidth: 2.6 * battery.k
                }
                BoltPath {
                    strokeColor: battery.fg
                    strokeWidth: 1 * battery.k
                }
            }
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                source: root.batteryIcon
                fallback: "battery"
                Layout.preferredWidth: Kirigami.Units.iconSizes.huge
                Layout.preferredHeight: Kirigami.Units.iconSizes.huge
            }

            ColumnLayout {
                spacing: 0
                Kirigami.Heading {
                    level: 1
                    text: i18n("%1%", root.capacity)
                }
                PlasmaComponents3.Label {
                    text: root.statusText()
                }
                PlasmaComponents3.Label {
                    visible: (root.info.powerMicroWatts ?? 0) !== 0
                    text: i18n("%1 W", Math.abs((root.info.powerMicroWatts ?? 0) / 1e6).toFixed(1))
                    opacity: 0.7
                }
            }
        }

        Kirigami.Separator { Layout.fillWidth: true }

        PlasmaComponents3.Label {
            text: i18n("Power profile")
            font.bold: true
        }

        RowLayout {
            Layout.fillWidth: true
            Repeater {
                model: [
                    { id: "power-saver", label: i18n("Power Save"), icon: "battery-profile-powersave" },
                    { id: "balanced", label: i18n("Balanced"), icon: "battery-profile-balanced" },
                    { id: "performance", label: i18n("Performance"), icon: "battery-profile-performance" }
                ]
                PlasmaComponents3.Button {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.label
                    icon.name: modelData.icon
                    checkable: true
                    checked: root.info.profile === modelData.id
                    onClicked: {
                        checked = Qt.binding(() => root.info.profile === modelData.id);
                        root.run("profile " + modelData.id);
                    }
                }
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Switches to Power Save on its own when you unplug.")
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }

        Kirigami.Separator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PlasmaComponents3.Label {
                    text: i18n("Battery protection")
                    font.bold: true
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: root.protectionText()
                    opacity: 0.7
                }
            }

            PlasmaComponents3.Switch {
                id: protectSwitch
                checked: root.info.protected === true && !root.askingPause
                onToggled: {
                    if (checked) {
                        root.askingPause = false;
                        root.run("protect on");
                    } else {
                        root.askingPause = true;
                    }
                    checked = Qt.binding(() => root.info.protected === true && !root.askingPause);
                }
            }
        }

        ColumnLayout {
            visible: root.askingPause
            Layout.fillWidth: true

            PlasmaComponents3.Label {
                text: i18n("Charge to 100% until:")
            }

            QQC2.ButtonGroup { id: untilGroup }

            PlasmaComponents3.RadioButton {
                id: untilDay
                text: i18n("Tomorrow")
                checked: true
                QQC2.ButtonGroup.group: untilGroup
                property string value: "day"
            }
            PlasmaComponents3.RadioButton {
                text: i18n("Next week")
                QQC2.ButtonGroup.group: untilGroup
                property string value: "week"
            }
            PlasmaComponents3.RadioButton {
                text: i18n("Indefinitely")
                QQC2.ButtonGroup.group: untilGroup
                property string value: "forever"
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                PlasmaComponents3.Button {
                    text: i18n("Turn off")
                    icon.name: "dialog-ok-apply"
                    onClicked: {
                        root.run("protect off " + untilGroup.checkedButton.value);
                        root.askingPause = false;
                        untilDay.checked = true;
                    }
                }
                PlasmaComponents3.Button {
                    text: i18n("Cancel")
                    icon.name: "dialog-cancel"
                    onClicked: {
                        root.askingPause = false;
                        untilDay.checked = true;
                    }
                }
            }
        }

        Kirigami.Separator { Layout.fillWidth: true }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: i18n("Health %1% · %2 cycles", root.info.health ?? 0, root.info.cycles ?? 0)
            opacity: 0.7
            font: Kirigami.Theme.smallFont
        }
    }
}
