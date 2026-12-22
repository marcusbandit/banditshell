pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property string screen

    readonly property real mark: Math.max(3, Math.round(Appearance.sizes.railMarkWidth * 0.27))

    implicitHeight: layout.total

    readonly property bool pressing: backstop.pressed

    signal held

    function slotAt(y: real): int {
        for (let i = 0; i < layout.count; i++) {
            const g = layout.at(i);
            if (y >= g.y - layout.stride / 2 && y <= g.y + g.h + layout.stride / 2)
                return i;
        }
        return -1;
    }

    WorkspaceModel {
        id: layout

        screen: root.screen
        base: root.mark
        pitch: Math.round(root.mark * 0.8)
        gap: root.mark
    }

    MouseArea {
        id: backstop

        Accessible.ignored: true

        anchors.left: parent.left
        anchors.right: parent.right
        y: -layout.stride / 2
        height: layout.total + layout.stride
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: layout.scrubbing

        onPressed: mouse => {
            root.held();
            const p = backstop.mapToItem(null, mouse.x, mouse.y);
            layout.scrubPress(p.x, p.y);
        }

        onPositionChanged: mouse => {
            if (!backstop.pressed)
                return;
            const p = backstop.mapToItem(null, mouse.x, mouse.y);
            layout.scrubMove(p.x, p.y);
        }

        onReleased: mouse => {
            if (layout.scrubRelease())
                return;
            const i = root.slotAt(mouse.y + backstop.y);
            if (i >= 0)
                Hypr.switchTo(layout.idAt(i));
        }

        onCanceled: layout.scrubCancel()

        onWheel: wheel => layout.scrubWheel(wheel)
    }

    Repeater {
        model: layout.count

        delegate: SquircleRect {
            id: pip

            required property int index

            readonly property var geom: layout.at(pip.index)
            readonly property var info: layout.slots[pip.index]
            readonly property bool isActive: layout.active === layout.idAt(pip.index)
            readonly property bool floating: pip.isActive && layout.eclipsed
            readonly property bool isOccupied: (pip.info?.windows?.length ?? 0) > 0

            Accessible.role: Accessible.PageTab
            Accessible.name: `Workspace ${layout.idAt(pip.index)}`
            Accessible.selectable: true
            Accessible.selected: pip.isActive
            Accessible.onPressAction: if (pip.enabled)
                Hypr.switchTo(layout.idAt(pip.index))

            x: Math.round((root.width - width) / 2)
            y: pip.geom.y
            width: Math.round(root.mark * (1 + lit.value))
            height: Math.max(0, pip.geom.h)
            radius: Math.min(Appearance.rounding.small, Math.min(width, height) / 2)

            color: pip.isOccupied ? Appearance.colour.textDim : Appearance.colour.fillStrong

            SquircleRect {
                anchors.fill: parent
                radius: pip.radius
                color: Appearance.colour.chosen
                opacity: lit.value * (1 - 0.6 * ring.value)
            }

            SquircleRect {
                anchors.fill: parent
                anchors.margins: -Math.max(2, Math.round(root.mark * 0.4))
                radius: Math.min(Appearance.rounding.small, Math.min(width, height) / 2)
                stroke: Appearance.colour.chosen
                strokeWidth: Math.max(1.5, root.mark / 4)
                opacity: ring.value
                visible: ring.value > 0.01
            }

            Follow {
                id: ring

                target: pip.floating ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Follow {
                id: lit

                target: pip.isActive ? 1 : 0
                speed: Appearance.animation.trackSpeed
                epsilon: 0.005
            }

            Component.onCompleted: lit.snap()
        }
    }
}
