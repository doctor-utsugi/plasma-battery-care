import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

// Separate window that asks how long to charge to 100% before protection comes back.
Window {
    id: dialog

    signal chosen(string until)

    property real openedAt: Date.now()

    function openWith(choice) {
        openedAt = Date.now();
        for (let i = 0; i < choices.count; ++i) {
            const button = choices.itemAt(i);
            if (button)
                button.radio.checked = button.modelData.value === choice;
        }
        show();
        raise();
        requestActivate();
        if (group.checkedButton)
            group.checkedButton.forceActiveFocus();
    }

    function step(delta) {
        const buttons = group.buttons;
        const at = buttons.indexOf(group.checkedButton);
        const next = buttons[Math.max(0, Math.min(buttons.length - 1, at + delta))];
        next.checked = true;
        next.forceActiveFocus();
    }

    function confirm() {
        if (!group.checkedButton)
            return;
        chosen(group.checkedButton.value);
        close();
    }

    function when(days) {
        return new Date(openedAt + days * 86400000).toLocaleString(Qt.locale(), "ddd d MMM, HH:mm");
    }

    title: i18n("Battery Protection")
    flags: Qt.Dialog
    width: Kirigami.Units.gridUnit * 24
    readonly property int fitHeight: Math.ceil(content.implicitHeight + Kirigami.Units.largeSpacing * 4)
    height: fitHeight
    minimumWidth: Kirigami.Units.gridUnit * 20
    minimumHeight: fitHeight
    color: Kirigami.Theme.backgroundColor

    Kirigami.Theme.colorSet: Kirigami.Theme.Window
    Kirigami.Theme.inherit: false

    QQC2.ButtonGroup { id: group }

    ColumnLayout {
        id: content
        x: Kirigami.Units.largeSpacing * 2
        y: Kirigami.Units.largeSpacing * 2
        width: dialog.width - Kirigami.Units.largeSpacing * 4
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            spacing: Kirigami.Units.largeSpacing

            Kirigami.Icon {
                source: "security-low"
                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                Layout.preferredHeight: Kirigami.Units.iconSizes.large
                Layout.alignment: Qt.AlignTop
            }

            ColumnLayout {
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Heading {
                    level: 4
                    text: i18n("Charge to 100% for a while?")
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: i18n("Protection turns itself back on when the time is up.")
                    opacity: 0.7
                }
            }
        }

        ColumnLayout {
            spacing: 0
            Repeater {
                id: choices
                model: [
                    { value: "day", label: i18n("Until tomorrow"), days: 1 },
                    { value: "week", label: i18n("Until next week"), days: 7 },
                    { value: "forever", label: i18n("Indefinitely"), days: 0 }
                ]
                ColumnLayout {
                    required property var modelData
                    property alias radio: radio
                    spacing: 0

                    QQC2.RadioButton {
                        id: radio
                        text: modelData.label
                        Keys.onUpPressed: dialog.step(-1)
                        Keys.onDownPressed: dialog.step(1)
                        Keys.onReturnPressed: dialog.confirm()
                        Keys.onEnterPressed: dialog.confirm()
                        QQC2.ButtonGroup.group: group
                        property string value: modelData.value
                    }
                    QQC2.Label {
                        Layout.leftMargin: radio.indicator.width + radio.spacing + radio.leftPadding
                        Layout.bottomMargin: Kirigami.Units.smallSpacing
                        text: modelData.days > 0 ? dialog.when(modelData.days) : i18n("Until you turn it back on")
                        opacity: 0.7
                        font: Kirigami.Theme.smallFont
                    }
                }
            }
        }

        RowLayout {
            Layout.topMargin: Kirigami.Units.smallSpacing
            Item { Layout.fillWidth: true }
            QQC2.Button {
                text: i18n("Cancel")
                icon.name: "dialog-cancel"
                onClicked: dialog.close()
            }
            QQC2.Button {
                text: i18n("Turn Off Protection")
                icon.name: "dialog-ok"
                highlighted: true
                enabled: group.checkedButton !== null
                onClicked: dialog.confirm()
            }
        }
    }

    Shortcut {
        sequences: [StandardKey.Cancel]
        onActivated: dialog.close()
    }
}
