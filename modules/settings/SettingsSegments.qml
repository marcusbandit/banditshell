pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components

Item {
    id: root

    Accessible.role: Accessible.Grouping
    Accessible.focusable: root.keyable

    property var options: []
    property var swatches: []
    property int current: -1
    property real segmentHeight: 44
    property bool single: false

    signal picked(int index)

    readonly property bool keyable: root.count > 1
    readonly property string adjusts: "horizontal"

    readonly property int count: root.options.length
    readonly property real gap: 2
    readonly property real pad: Appearance.padding.small
    readonly property real swatchRoom: root.swatches.length > 0 ? 18 + Appearance.padding.small : 0
    readonly property real widest: {
        ink.font;
        return root.options.reduce((most, o) => Math.max(most, Math.ceil(ink.advanceWidth(o))), 0) + root.swatchRoom + root.pad * 2;
    }
    readonly property int columns: {
        const fit = Math.max(1, Math.floor((root.width + root.gap) / (root.widest + root.gap)));
        if (root.single || fit >= root.count)
            return Math.max(1, root.count);
        const rows = Math.ceil(root.count / fit);
        return Math.ceil(root.count / rows);
    }
    readonly property int rows: Math.ceil(root.count / root.columns)

    function adjust(steps: int): void {
        const to = Math.max(0, Math.min(root.count - 1, root.current + steps));
        if (to !== root.current)
            root.picked(to);
    }

    implicitWidth: root.count * (root.widest + root.gap) - root.gap
    implicitHeight: root.rows * (root.segmentHeight + root.gap) - root.gap

    FontMetrics {
        id: ink

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        font.weight: Font.DemiBold
    }

    FocusMark {
        shown: root.activeFocus
    }

    Repeater {
        model: root.options

        delegate: SquircleRect {
            id: seg

            required property string modelData
            required property int index

            Accessible.role: Accessible.RadioButton
            Accessible.name: seg.modelData
            Accessible.checkable: true
            Accessible.checked: seg.on
            Accessible.onPressAction: seg.pickFromTree()
            Accessible.onToggleAction: seg.pickFromTree()

            function pickFromTree(): void {
                if (root.enabled)
                    root.picked(seg.index);
            }

            readonly property int line: Math.floor(seg.index / root.columns)
            readonly property int column: seg.index % root.columns
            readonly property int across: seg.line === root.rows - 1 ? root.count - seg.line * root.columns : root.columns
            readonly property real share: (root.width - (seg.across - 1) * root.gap) / seg.across
            readonly property bool on: seg.index === root.current
            readonly property real round: Appearance.rounding.normal * 0.8
            readonly property real seam: 4

            function corner(outer: bool): real {
                return outer ? seg.round : seg.seam + (seg.round - seg.seam) * lit.value;
            }

            x: seg.column * (seg.share + root.gap)
            y: seg.line * (root.segmentHeight + root.gap)
            width: seg.share
            height: root.segmentHeight
            topLeftRadius: seg.corner(seg.line === 0 && seg.column === 0)
            topRightRadius: seg.corner(seg.line === 0 && seg.column === seg.across - 1)
            bottomLeftRadius: seg.corner(seg.line === root.rows - 1 && seg.column === 0)
            bottomRightRadius: seg.corner(seg.line === root.rows - 1 && seg.column === seg.across - 1)
            color: Appearance.blend(press.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill, Appearance.colour.chosen, lit.value)

            Follow {
                id: lit

                target: seg.on ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Row {
                anchors.centerIn: parent
                spacing: Appearance.padding.small

                SquircleRect {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    radius: 6
                    visible: root.swatchRoom > 0
                    color: root.swatches[seg.index] ?? "transparent"
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, seg.width - root.swatchRoom - root.pad)
                    text: seg.modelData
                    elide: Text.ElideRight
                    font.weight: seg.on ? Font.DemiBold : Font.Normal
                    color: seg.on ? Appearance.colour.onChosen : Appearance.colour.text
                }
            }

            MouseArea {
                id: press

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(seg.index)
            }
        }
    }
}
