pragma ComponentBehavior: Bound

import QtQuick
import qs.config

Item {
    id: root

    Accessible.role: Accessible.Grouping
    Accessible.focusable: root.keyable

    property var options: []

    property int current: 0

    property var swatches: []

    property bool fit: false

    property real zoom: 1

    property string family: Appearance.font.family

    property bool connected: false
    readonly property real gap: root.connected ? Appearance.button.seam : 0
    readonly property real gaps: root.gap * Math.max(0, root.count - 1)

    readonly property int textSize: Math.round(Appearance.font.size.small * root.zoom)
    readonly property real pad: Math.round(Appearance.padding.normal * root.zoom)

    signal picked(int index)

    readonly property bool keyable: root.count > 1
    readonly property string adjusts: "horizontal"

    function adjust(steps: int): void {
        const to = Math.max(0, Math.min(root.count - 1, root.current + steps));
        if (to !== root.current)
            root.picked(to);
    }

    readonly property int count: root.options.length

    readonly property real segment: root.count > 0 ? (root.width - root.gaps) / root.count : root.width

    readonly property real swatchRoom: root.swatches.length > 0 ? 18 + Appearance.padding.small : 0

    readonly property var widths: {
        ink.font;
        return root.options.map(o => Math.ceil(ink.advanceWidth(o)) + root.swatchRoom + root.pad * 2);
    }
    readonly property real natural: root.count * root.widths.reduce((a, b) => Math.max(a, b), 0) + root.gaps
    readonly property real compact: root.widths.reduce((a, b) => a + b, 0) + root.gaps

    function segmentX(i: int): real {
        return (root.fit ? root.widths.slice(0, i).reduce((a, b) => a + b, 0) : i * root.segment) + i * root.gap;
    }

    function segmentWidth(i: int): real {
        return root.fit ? root.widths[i] ?? 0 : root.segment;
    }

    implicitWidth: root.fit ? root.compact : root.natural
    implicitHeight: Math.max(Appearance.sizes.minTarget, Math.round((Appearance.font.line.small + Appearance.padding.small * 2) * root.zoom))
    width: implicitWidth
    height: implicitHeight

    FontMetrics {
        id: ink

        font.family: root.family
        font.pixelSize: root.textSize
    }

    Follow {
        id: slide

        speed: Appearance.animation.trackSpeed
        target: root.segmentX(root.current)
    }

    Follow {
        id: span

        speed: Appearance.animation.trackSpeed
        target: root.segmentWidth(root.current)
    }

    function settle(): void {
        slide.snap();
        span.snap();
    }

    Component.onCompleted: root.settle()
    onSegmentChanged: root.settle()
    onFitChanged: root.settle()
    onWidthsChanged: root.settle()

    SquircleRect {
        anchors.fill: parent
        visible: !root.connected
        pill: "place"
        color: Appearance.colour.fill
    }

    SquircleRect {
        x: slide.value
        width: span.value
        height: parent.height
        pill: "place"
        color: Appearance.colour.chosen
        visible: !root.connected && root.current >= 0 && root.current < root.count
    }

    FocusMark {
        shown: root.activeFocus
        pill: "place"
    }

    Repeater {
        model: root.options

        delegate: Item {
            id: seg

            required property string modelData
            required property int index

            Accessible.role: Accessible.RadioButton
            Accessible.name: seg.modelData
            Accessible.checkable: true
            Accessible.checked: seg.index === root.current
            Accessible.onPressAction: seg.pickFromTree()
            Accessible.onToggleAction: seg.pickFromTree()

            function pickFromTree(): void {
                if (root.enabled)
                    root.picked(seg.index);
            }

            readonly property real covered: root.connected ? pick.value : seg.width > 0 ? Math.max(0, 1 - Math.abs(slide.value - seg.x) / seg.width) : 0
            readonly property real round: root.height / 2
            readonly property real seamRound: Appearance.button.seamRadius
            readonly property real leftRound: seg.index === 0 ? seg.round : seg.seamRound + (seg.round - seg.seamRound) * Math.max(0, pick.value)
            readonly property real rightRound: seg.index === root.count - 1 ? seg.round : seg.seamRound + (seg.round - seg.seamRound) * Math.max(0, pick.value)

            x: root.segmentX(seg.index)
            width: root.segmentWidth(seg.index)
            height: root.height

            Spring {
                id: pick

                target: seg.index === root.current ? 1 : 0
                stiffness: 300
                damping: 20
                epsilon: 0.002
                Component.onCompleted: snap()
            }

            SquircleRect {
                anchors.fill: parent
                anchors.topMargin: press.pressed ? Appearance.padding.hair : 0
                anchors.bottomMargin: press.pressed ? Appearance.padding.hair : 0
                visible: root.connected
                topLeftRadius: seg.leftRound
                bottomLeftRadius: seg.leftRound
                topRightRadius: seg.rightRound
                bottomRightRadius: seg.rightRound
                color: press.containsMouse && seg.index !== root.current ? Appearance.colour.fillStrong : Appearance.colour.fill

                SquircleRect {
                    anchors.fill: parent
                    topLeftRadius: seg.leftRound
                    bottomLeftRadius: seg.leftRound
                    topRightRadius: seg.rightRound
                    bottomRightRadius: seg.rightRound
                    color: Appearance.colour.chosen
                    opacity: Math.max(0, Math.min(1, pick.value))
                }
            }

            StyledText {
                id: label

                Accessible.ignored: true
                anchors.fill: parent
                leftPadding: root.swatchRoom

                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter

                text: seg.modelData
                font.family: root.family
                font.pixelSize: root.textSize

                color: seg.covered > 0.5 ? Appearance.colour.onChosen : Appearance.colour.text
            }

            SquircleRect {
                x: (seg.width - root.swatchRoom - label.contentWidth) / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 18
                height: 18
                radius: 6
                color: root.swatches[seg.index] ?? "transparent"
                stroke: label.color
                strokeWidth: seg.covered > 0.5 ? 1.5 : 0
                visible: root.swatchRoom > 0
            }

            MouseArea {
                id: press

                anchors.fill: parent
                hoverEnabled: root.connected
                cursorShape: Qt.PointingHandCursor

                onClicked: root.picked(seg.index)
            }
        }
    }
}
