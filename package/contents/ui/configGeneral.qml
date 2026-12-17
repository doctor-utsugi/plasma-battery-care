import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

// The charge limit and the automatic power profiles are read from the system each time
// this page opens and written straight back, so they match System Settings.
KCM.SimpleKCM {
    id: page

    property string cfg_defaultPause
    property bool cfg_showLimitMark
    property bool cfg_showNumber
    property bool cfg_designPercent

    readonly property string helper: "$HOME/.local/bin/battery-care"
    property var system: null
    property int chargeLimit: 80
    property bool supported: true
    property bool restarts: true
    property bool saverOnBattery: true
    property bool balancedOnAc: true
    property bool dimOnBattery: false
    property int dimLevel: 50

    readonly property bool unsavedChanges: system !== null
        && (chargeLimit !== system.limit
            || saverOnBattery !== system.saverOnBattery
            || balancedOnAc !== system.balancedOnAc
            || dimOnBattery !== system.dimOnBattery
            || (dimOnBattery && dimLevel !== system.dimLevel))

    function saveConfig() {
        if (!unsavedChanges)
            return;
        const steps = [];
        if (chargeLimit !== system.limit)
            steps.push(helper + " limit " + chargeLimit);
        if (saverOnBattery !== system.saverOnBattery)
            steps.push(helper + " autoprofile battery " + (saverOnBattery ? "on" : "off"));
        if (balancedOnAc !== system.balancedOnAc)
            steps.push(helper + " autoprofile ac " + (balancedOnAc ? "on" : "off"));
        if (dimOnBattery !== system.dimOnBattery || (dimOnBattery && dimLevel !== system.dimLevel))
            steps.push(helper + " dim battery " + (dimOnBattery ? dimLevel : "off"));
        // Detached so it finishes even when OK closes this window straight away.
        exec.connectSource("(" + steps.join("; ") + "; " + helper + " status) >/dev/null 2>&1 &");
        system = { limit: chargeLimit, saverOnBattery: saverOnBattery, balancedOnAc: balancedOnAc,
                   dimOnBattery: dimOnBattery, dimLevel: dimLevel };
    }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (!source.endsWith(" status"))
                return;
            try {
                const s = JSON.parse(data.stdout);
                page.chargeLimit = Math.max(60, Math.min(95, s.limit));
                page.supported = s.supported !== false;
                page.restarts = s.restartBelow !== null && s.restartBelow !== undefined;
                page.saverOnBattery = s.saverOnBattery;
                page.balancedOnAc = s.balancedOnAc;
                page.dimOnBattery = s.dimOnBattery !== null && s.dimOnBattery !== undefined;
                if (page.dimOnBattery)
                    page.dimLevel = Math.max(10, Math.min(100, s.dimOnBattery));
                page.system = { limit: page.chargeLimit, saverOnBattery: s.saverOnBattery, balancedOnAc: s.balancedOnAc,
                                dimOnBattery: page.dimOnBattery, dimLevel: page.dimLevel };
            } catch (e) {
                console.warn("battery-care: bad status output", data.stdout, data.stderr);
            }
        }
    }

    Component.onCompleted: exec.connectSource(helper + " status")

    Kirigami.FormLayout {
        enabled: page.system !== null

        RowLayout {
            Kirigami.FormData.label: i18n("Charge limit:")
            visible: page.supported
            QQC2.Slider {
                id: limit
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                from: 60
                to: 95
                stepSize: 5
                snapMode: QQC2.Slider.SnapAlways
                value: page.chargeLimit
                onMoved: page.chargeLimit = value
            }
            QQC2.Label {
                text: i18n("%1%", page.chargeLimit)
                font.bold: true
            }
        }

        QQC2.Label {
            visible: page.supported
            text: page.restarts
                ? i18n("Stops charging here and starts again below %1%. The same limit as in System Settings.", page.chargeLimit - 5)
                : i18n("Stops charging here. The same limit as in System Settings.")
            opacity: 0.7
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("When pausing, default to:")
            visible: page.supported
            textRole: "text"
            valueRole: "value"
            model: [
                { value: "day", text: i18n("Until tomorrow") },
                { value: "week", text: i18n("Until next week") },
                { value: "forever", text: i18n("Indefinitely") }
            ]
            Component.onCompleted: currentIndex = indexOfValue(cfg_defaultPause)
            onActivated: cfg_defaultPause = currentValue
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Icon:")
            text: i18n("Mark the charge limit")
            checked: cfg_showLimitMark
            onToggled: cfg_showLimitMark = checked
        }

        QQC2.CheckBox {
            text: i18n("Show the number")
            checked: cfg_showNumber
            onToggled: cfg_showNumber = checked
        }

        QQC2.CheckBox {
            text: i18n("Count against the capacity when new")
            checked: cfg_designPercent
            onToggled: cfg_designPercent = checked
        }

        QQC2.Label {
            text: i18n("A worn battery then never reaches 100%: the number shows the charge it really holds.")
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
        }

        QQC2.CheckBox {
            Kirigami.FormData.label: i18n("Power profile:")
            text: i18n("Power Save on battery")
            checked: page.saverOnBattery
            onToggled: page.saverOnBattery = checked
        }

        QQC2.CheckBox {
            text: i18n("Balanced when plugged in")
            checked: page.balancedOnAc
            onToggled: page.balancedOnAc = checked
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Screen:")
            QQC2.CheckBox {
                text: i18n("Dim on battery to")
                checked: page.dimOnBattery
                onToggled: page.dimOnBattery = checked
            }
            QQC2.Slider {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                enabled: page.dimOnBattery
                from: 10
                to: 100
                stepSize: 10
                snapMode: QQC2.Slider.SnapAlways
                value: page.dimLevel
                onMoved: page.dimLevel = value
            }
            QQC2.Label {
                enabled: page.dimOnBattery
                text: i18n("%1%", page.dimLevel)
            }
        }

        QQC2.Label {
            text: i18n("Shared with System Settings › Power Management.")
            opacity: 0.7
        }
    }
}
