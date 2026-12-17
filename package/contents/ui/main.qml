import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.plasma5support as P5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    readonly property string helper: "$HOME/.local/bin/battery-care"
    readonly property var cfg: Plasmoid.configuration
    property var info: ({})

    readonly property int capacity: cfg.designPercent && info.designCapacity !== undefined ? info.designCapacity : (info.capacity ?? 0)
    readonly property var acData: power.data["AC Adapter"]
    readonly property bool pluggedIn: acData && acData["Plugged in"] !== undefined ? acData["Plugged in"] : info.acOnline === true
    readonly property bool charging: info.status === "Charging"
    readonly property bool supported: info.supported !== false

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
            if (pluggedIn && info.protected && info.capacity > info.threshold)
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

    function powerText() {
        const watts = Math.abs((info.powerMicroWatts ?? 0) / 1e6).toFixed(1);
        if (watts === "0.0")
            return "";
        return charging ? i18n("%1 W from the charger", watts) : i18n("%1 W", watts);
    }

    function protectionText() {
        if (info.protected)
            return i18n("Charging stops at %1%", info.threshold);
        if (typeof info.pausedUntil === "number") {
            const when = new Date(info.pausedUntil * 1000).toLocaleString(Qt.locale(), "ddd d MMM, HH:mm");
            return i18n("Off until %1, then back on", when);
        }
        return i18n("Off, charges to 100%");
    }

    function profileHint() {
        const saver = info.saverOnBattery === true;
        const balanced = info.balancedOnAc === true;
        if (saver && balanced)
            return i18n("Switches to Power Save when you unplug, back to Balanced when you plug in.");
        if (saver)
            return i18n("Switches to Power Save when you unplug.");
        if (balanced)
            return i18n("Switches to Balanced when you plug in.");
        return "";
    }

    function askToPause() {
        root.expanded = false;
        pauseDialog.openWith(cfg.defaultPause);
    }

    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 10
    preferredRepresentation: compactRepresentation

    Plasmoid.icon: "battery-" + String(Math.min(100, Math.round(capacity / 10) * 10)).padStart(3, "0") + (pluggedIn ? "-charging" : "")
    toolTipMainText: i18n("Battery %1%", capacity)
    toolTipSubText: supported ? statusText() + "\n" + i18n("Protection: %1", protectionText()) : statusText()

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Turn Protection Off…")
            icon.name: "security-low"
            visible: root.supported && root.info.protected === true
            onTriggered: root.askToPause()
        },
        PlasmaCore.Action {
            text: i18n("Turn Protection On")
            icon.name: "security-high"
            visible: root.supported && root.info.protected === false
            onTriggered: root.run("protect on")
        }
    ]

    onExpandedChanged: {
        if (root.expanded)
            refresh();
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

    // Plasma pushes charger and battery changes here, so the icon updates at once.
    P5Support.DataSource {
        id: power
        engine: "powermanagement"
        connectedSources: ["AC Adapter", "Battery"]
        onNewData: root.refresh()
    }

    Timer {
        interval: root.expanded ? 2000 : 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    PauseDialog {
        id: pauseDialog
        onChosen: until => root.run("protect off " + until)
    }

    compactRepresentation: MouseArea {
        id: compact
        Layout.minimumWidth: glyph.width + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        BatteryGlyph {
            id: glyph
            anchors.centerIn: parent
            height: Math.round(Math.min(compact.height, Kirigami.Units.iconSizes.smallMedium) * 18 / 22)
            capacity: root.capacity
            pluggedIn: root.pluggedIn
            charging: root.charging
            limitActive: root.info.protected === true
            threshold: root.info.threshold ?? 80
            showLimitMark: root.cfg.showLimitMark
            showNumber: root.cfg.showNumber
        }
    }

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 21
        Layout.minimumWidth: Kirigami.Units.gridUnit * 18
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing

            BatteryGlyph {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.4
                Layout.preferredWidth: Math.round(Kirigami.Units.gridUnit * 2.4 * 28 / 18)
                capacity: root.capacity
                pluggedIn: root.pluggedIn
                charging: root.charging
                limitActive: root.info.protected === true
                threshold: root.info.threshold ?? 80
                showLimitMark: root.cfg.showLimitMark
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Kirigami.Heading {
                    level: 1
                    text: i18n("%1%", root.capacity)
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: root.statusText()
                }
                PlasmaComponents3.Label {
                    visible: text !== ""
                    text: root.powerText()
                    opacity: 0.7
                    font: Kirigami.Theme.smallFont
                }
            }

            PlasmaComponents3.ToolButton {
                Layout.alignment: Qt.AlignTop
                icon.name: "configure"
                display: QQC2.AbstractButton.IconOnly
                text: i18n("Battery Care Settings")
                onClicked: Plasmoid.internalAction("configure").trigger()
                PlasmaComponents3.ToolTip.text: text
                PlasmaComponents3.ToolTip.visible: hovered
            }
        }

        Kirigami.Separator { Layout.fillWidth: true }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.smallSpacing * 2

            PlasmaComponents3.Label {
                text: i18n("Power profile").toUpperCase()
                font: Kirigami.Theme.smallFont
                opacity: 0.7
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                Repeater {
                    model: [
                        { id: "power-saver", label: i18n("Power Save"), icon: "battery-profile-powersave" },
                        { id: "balanced", label: i18n("Balanced"), icon: "battery-profile-balanced" },
                        { id: "performance", label: i18n("Performance"), icon: "battery-profile-performance" }
                    ]
                    PlasmaComponents3.Button {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        display: QQC2.AbstractButton.TextUnderIcon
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
                visible: text !== ""
                wrapMode: Text.WordWrap
                text: root.profileHint()
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
            visible: root.supported
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: Kirigami.Units.largeSpacing
            spacing: Kirigami.Units.largeSpacing
            visible: root.supported

            Kirigami.Icon {
                source: root.info.protected ? "security-high" : "security-low"
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
            }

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
                    font: Kirigami.Theme.smallFont
                }
            }

            PlasmaComponents3.Switch {
                checked: root.info.protected === true
                onToggled: {
                    if (checked)
                        root.run("protect on");
                    else
                        root.askToPause();
                    checked = Qt.binding(() => root.info.protected === true);
                }
            }
        }

        Kirigami.Separator { Layout.fillWidth: true }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Kirigami.Units.largeSpacing
            Layout.rightMargin: Kirigami.Units.largeSpacing
            Layout.topMargin: Kirigami.Units.smallSpacing * 2
            Layout.bottomMargin: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("Health %1%", root.info.health ?? 0)
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label {
                text: i18np("%1 cycle", "%1 cycles", root.info.cycles ?? 0)
                opacity: 0.7
                font: Kirigami.Theme.smallFont
            }
        }
    }
}
