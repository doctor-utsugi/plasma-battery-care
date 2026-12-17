import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// Borderless battery pill drawn on a 28x18 grid scaled by k. The number is knocked out of the fill.
Item {
    id: glyph

    property int capacity: 0
    property bool pluggedIn: false
    property bool charging: false
    property bool showLimitMark: false
    property bool showNumber: true
    property bool limitActive: false
    property int threshold: 80
    property color fg: Kirigami.Theme.textColor
    property color bg: Kirigami.Theme.backgroundColor

    readonly property real k: height / 18
    readonly property bool dark: Kirigami.ColorUtils.brightnessForColor(bg) === Kirigami.ColorUtils.Dark
    readonly property bool warn: capacity <= 20
    readonly property color fill: capacity <= 10 ? Kirigami.Theme.negativeTextColor
        : warn ? Kirigami.Theme.neutralTextColor : fg
    readonly property color ink: warn ? "#202326" : bg

    implicitHeight: 18
    implicitWidth: 28 * k
    width: Math.round(28 * k)

    Rectangle {
        y: 2.5 * glyph.k
        width: 24 * glyph.k
        height: 13 * glyph.k
        radius: 3.5 * glyph.k
        color: Qt.rgba(glyph.fg.r, glyph.fg.g, glyph.fg.b, glyph.dark ? 0.3 : 0.2)
    }

    Rectangle {
        visible: !glyph.pluggedIn
        x: 25 * glyph.k
        y: 6.5 * glyph.k
        width: 2 * glyph.k
        height: 5 * glyph.k
        radius: glyph.k
        color: Qt.rgba(glyph.fg.r, glyph.fg.g, glyph.fg.b, glyph.dark ? 0.45 : 0.35)
    }

    Item {
        id: inner
        x: 1.5 * glyph.k
        y: 4 * glyph.k
        width: 21 * glyph.k
        height: 10 * glyph.k

        readonly property real limitX: width * glyph.threshold / 100
        readonly property bool marked: glyph.showLimitMark && glyph.limitActive

        Text {
            id: label
            visible: glyph.showNumber
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 0.3 * glyph.k
            text: glyph.capacity
            color: glyph.fg
            renderType: Text.CurveRendering
            font.bold: true
            font.pixelSize: Math.round(11.5 * glyph.k)
            font.letterSpacing: -0.5 * glyph.k
        }

        Repeater {
            model: inner.marked ? 2 : 0
            Rectangle {
                required property int index
                x: inner.limitX - width
                y: index === 0 ? 0 : inner.height - height
                width: Math.max(1, Math.round(glyph.k))
                height: 2 * glyph.k
                color: glyph.fg
            }
        }

        Rectangle {
            id: level
            width: inner.width * Math.max(0, Math.min(100, glyph.capacity)) / 100
            height: inner.height
            radius: 2.2 * glyph.k
            color: glyph.fill
        }

        Item {
            width: level.width
            height: inner.height
            clip: true

            Text {
                visible: label.visible
                x: label.x
                y: label.y
                text: label.text
                color: glyph.ink
                renderType: Text.CurveRendering
                font: label.font
            }

            Repeater {
                model: inner.marked ? 2 : 0
                Rectangle {
                    required property int index
                    x: inner.limitX - width
                    y: index === 0 ? 0 : inner.height - height
                    width: Math.max(1, Math.round(glyph.k))
                    height: 2 * glyph.k
                    color: glyph.ink
                }
            }
        }
    }

    Shape {
        visible: glyph.pluggedIn
        x: 22.4 * glyph.k
        y: 4.2 * glyph.k
        width: 6 * glyph.k
        height: 9.6 * glyph.k
        preferredRendererType: Shape.CurveRenderer

        component BoltPath: ShapePath {
            scale: Qt.size(glyph.k * 0.86, glyph.k * 0.86)
            joinStyle: ShapePath.RoundJoin
            fillColor: glyph.charging ? glyph.fg : glyph.bg
            startX: 4.2; startY: 0
            PathLine { x: 0; y: 6.3 }
            PathLine { x: 3; y: 6.3 }
            PathLine { x: 2.4; y: 11 }
            PathLine { x: 7; y: 4.5 }
            PathLine { x: 4; y: 4.5 }
            PathLine { x: 4.2; y: 0 }
        }

        BoltPath {
            strokeColor: glyph.bg
            strokeWidth: 2.6
        }
        BoltPath {
            strokeColor: glyph.fg
            strokeWidth: 1.1
        }
    }
}
