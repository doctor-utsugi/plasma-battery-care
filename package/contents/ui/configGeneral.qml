import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property int cfg_chargeLimit
    property string cfg_defaultPause
    property bool cfg_showLimitMark
    property bool cfg_showNumber
    property bool cfg_saverOnBattery
    property bool cfg_balancedOnAc

    Kirigami.FormLayout {
        RowLayout {
            Kirigami.FormData.label: i18n("Charge limit:")
            QQC2.Slider {
                id: limit
                Layout.preferredWidth: Kirigami.Units.gridUnit * 12
                from: 60
                to: 95
                stepSize: 5
                snapMode: QQC2.Slider.SnapAlways
                value: cfg_chargeLimit
                onMoved: cfg_chargeLimit = value
            }
            QQC2.Label {
                text: i18n("%1%", limit.value)
                font.bold: true
            }
        }

        QQC2.Label {
            text: i18n("Stops charging here and starts again below %1%.", limit.value - 5)
            opacity: 0.7
        }

        QQC2.ComboBox {
            Kirigami.FormData.label: i18n("When pausing, default to:")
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
            Kirigami.FormData.label: i18n("Power profile:")
            text: i18n("Power Save on battery")
            checked: cfg_saverOnBattery
            onToggled: cfg_saverOnBattery = checked
        }

        QQC2.CheckBox {
            text: i18n("Balanced when plugged in")
            checked: cfg_balancedOnAc
            onToggled: cfg_balancedOnAc = checked
        }
    }
}
