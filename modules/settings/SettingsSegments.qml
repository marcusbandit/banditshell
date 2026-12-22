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
    property real segmentHeight: SettingsLook.control
    property color hue: SettingsLook.hue
    property bool single: false

    signal picked(int index)

    readonly property bool keyable: root.count > 1
    readonly property string adjusts: "horizontal"

    readonly property int count: root.options.length
    readonly property real gap: 2
    readonly property real inset: 4
    readonly property real pad: Appearance.padding.small
    readonly property real swatchRoom: root.swatches.length > 0 ? 18 + Appearance.padding.small : 0
    readonly property real widest: {
        ink.font;
        return root.options.reduce((most, o) => Math.max(most, Math.ceil(ink.advanceWidth(o))), 0) + root.swatchRoom + root.pad * 2;
    }
    readonly property int columns: {
        const fit = Math.max(1, Math.floor((root.width - root.inset * 2 + root.gap) / (root.widest + root.gap)));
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

    implicitWidth: root.count * (root.widest + root.gap) - root.gap + root.inset * 2
    implicitHeight: root.rows * (root.segmentHeight - root.inset * 2 + root.gap) - root.gap + root.inset * 2

    FontMetrics {
        id: ink

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        font.weight: Font.DemiBold
    }

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        rim: 1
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
            readonly property real share: (root.width - root.inset * 2 - (seg.across - 1) * root.gap) / seg.across
            readonly property bool on: seg.index === root.current

            x: root.inset + seg.column * (seg.share + root.gap)
            y: root.inset + seg.line * (seg.height + root.gap)
            width: seg.share
            height: root.segmentHeight - root.inset * 2
            radius: Appearance.rounding.normal - root.inset
            color: Appearance.blend(Qt.alpha(Appearance.colour.fillStrong, press.containsMouse ? Appearance.colour.fillStrong.a : 0), root.hue, lit.value)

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
                    width: Math.min(implicitWidth, seg.width - root.swatchRoom - root.pad / 2)
                    text: seg.modelData
                    elide: Text.ElideRight
                    font.weight: seg.on ? Font.Bold : Font.Normal
                    color: seg.on ? SettingsLook.inkOn(root.hue) : Appearance.colour.text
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
