pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "menu-aim.js" as Aim

Item {
    id: root

    property var actions: []
    property GlassSource backdrop: null
    property bool open: false

    property int selected: 0

    property int worn: -1

    property real atX: 0
    property real atY: 0

    property int inner: -1
    property bool deep: false
    property int innerSelected: 0
    property int pending: -1
    property point pointer: Qt.point(-1, -1)
    property var anchor: null

    readonly property var innerActions: root.inner >= 0 ? root.actions[root.inner]?.children ?? [] : []
    readonly property Component innerPane: root.inner >= 0 ? root.actions[root.inner]?.pane ?? null : null
    readonly property Component readyPane: root.open ? root.actions.find(a => a?.pane)?.pane ?? null : null
    readonly property var nesting: root.open ? root.actions.filter(a => a?.children?.length) : []
    readonly property real reach: Math.max(root.readyPane ? paneHost.width : 0, probes.implicitWidth)

    signal closed

    function popup(x: real, y: real, list: var, start: var): void {
        root.actions = list ?? [];
        root.leave();
        if (!root.actions.length)
            return;
        const at = typeof start === "number" && start >= 0 ? start : -1;
        root.atX = x;
        root.atY = y;
        root.worn = at;
        root.selected = Math.min(root.actions.length - 1, at);

        root.open = true;
    }

    function close(): void {
        if (!root.open)
            return;
        root.open = false;
        root.leave();
        root.closed();
    }

    function choose(index: int): void {
        if (index >= 0 && index < root.actions.length)
            root.selected = index;
    }

    function move(delta: int): void {
        if (root.deep) {
            if (root.innerPane)
                return;
            root.innerSelected = Math.max(0, Math.min(root.innerActions.length - 1, root.innerSelected + delta));
            return;
        }
        root.leave();
        root.choose(Math.max(0, Math.min(root.actions.length - 1, root.selected + delta)));
    }

    function nests(index: int): bool {
        return !!root.actions[index]?.children?.length || !!root.actions[index]?.pane;
    }

    function enter(index: int): bool {
        if (!root.nests(index))
            return false;
        root.selected = index;
        if (root.inner !== index) {
            root.inner = index;
            root.innerSelected = 0;
            root.anchor = root.pointer.x >= 0 ? {
                x: root.pointer.x,
                y: root.pointer.y
            } : null;
        }
        return true;
    }

    function leave(): void {
        settle.stop();
        root.pending = -1;
        root.deep = false;
        root.inner = -1;
    }

    function run(action: var): void {
        root.close();
        if (action?.run)
            action.run();
    }

    function activate(index: int): void {
        if (root.deep) {
            if (!root.innerPane)
                root.run(root.innerActions[root.innerSelected]);
            return;
        }
        if (root.enter(index)) {
            root.deep = true;
            return;
        }
        root.run(root.actions[index]);
    }

    function key(event: var): bool {
        if (!root.open)
            return false;
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Tab:
            root.move(1);
            return true;
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            root.move(-1);
            return true;
        case Qt.Key_Right:
            if (!root.deep && root.enter(root.selected))
                root.deep = true;
            return true;
        case Qt.Key_Left:
            if (root.inner >= 0)
                root.leave();
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.activate(Math.max(0, root.selected));
            return true;
        case Qt.Key_Escape:
            if (root.inner >= 0)
                root.leave();
            else
                root.close();
            return true;
        }
        return false;
    }

    function innerBox(): var {
        return {
            x: root.innerX,
            y: root.innerY,
            width: root.innerWidth,
            height: root.innerHeight
        };
    }

    function aiming(): bool {
        return root.inner >= 0 && Aim.inZone(root.pointer, root.anchor, root.innerBox(), root.innerLeft);
    }

    function aimZone(): var {
        return root.inner >= 0 && root.open && root.anchor ? Aim.outline(root.anchor, root.innerBox(), root.innerLeft) : [];
    }

    function track(x: real, y: real): void {
        root.pointer = Qt.point(x, y);
        if (root.pending >= 0)
            root.judge();
    }

    function judge(): void {
        if (root.aiming())
            settle.restart();
        else
            root.drop();
    }

    function drop(): void {
        settle.stop();
        const to = root.pending;
        root.pending = -1;
        if (to < 0)
            return;
        root.inner = -1;
        root.choose(to);
    }

    function hoverMain(index: int): void {
        root.deep = false;
        if (root.inner >= 0 && index !== root.inner) {
            root.pending = index;
            root.judge();
            return;
        }
        root.choose(index);
    }

    function hoverInner(index: int): void {
        settle.stop();
        root.pending = -1;
        root.selected = root.inner;
        root.deep = true;
        root.innerSelected = index;
    }

    function hoverPane(): void {
        settle.stop();
        root.pending = -1;
        root.selected = root.inner;
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: root.judge()
    }

    HoverHandler {
        enabled: root.open
        onPointChanged: root.track(point.position.x, point.position.y)
    }

    property real zoom: 1

    readonly property real sized: Math.min(root.zoom, Math.max(1, (root.bottomEdge - root.topEdge) / Math.max(1, main.plainHeight)))

    readonly property real edge: Appearance.padding.normal
    property var margins: ({
            top: 0,
            right: 0,
            bottom: 0,
            left: 0
        })
    readonly property real leftEdge: root.margins.left + root.edge
    readonly property real topEdge: root.margins.top + root.edge
    readonly property real rightEdge: root.width - root.margins.right - root.edge
    readonly property real bottomEdge: root.height - root.margins.bottom - root.edge

    readonly property bool flipX: root.atX + main.width > root.rightEdge
    readonly property bool flipY: root.atY + main.height > root.bottomEdge
    readonly property real originX: Math.max(root.leftEdge, Math.min(root.flipX ? root.atX - main.width : root.atX, root.rightEdge - main.width))
    readonly property real originY: Math.max(root.topEdge, Math.min(root.flipY ? root.atY - main.height : root.atY, root.bottomEdge - main.height))

    readonly property real innerWidth: root.innerPane ? paneHost.width : sub.width
    readonly property real innerHeight: root.innerPane ? paneHost.height : sub.height
    readonly property real apart: Appearance.padding.small
    readonly property real roomRight: root.rightEdge - main.x - main.width - root.apart
    readonly property real roomLeft: main.x - root.leftEdge - root.apart
    readonly property bool innerLeft: root.roomRight < root.reach && root.roomLeft > root.roomRight
    readonly property real innerX: root.innerLeft ? Math.max(root.leftEdge, main.x - root.innerWidth - root.apart) : Math.min(main.x + main.width + root.apart, root.rightEdge - root.innerWidth)
    readonly property real innerY: Math.max(root.topEdge, Math.min(main.y + main.rowTop(Math.max(0, root.inner)), root.bottomEdge - root.innerHeight))

    visible: root.open

    onOpenChanged: if (root.open)
        root.forceActiveFocus()

    Keys.onEscapePressed: {
        if (root.inner >= 0)
            root.leave();
        else
            root.close();
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.open

        Accessible.ignored: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: root.close()
    }

    ActionMenu {
        id: main

        x: root.originX
        y: root.originY
        width: implicitWidth
        height: implicitHeight

        backdrop: root.backdrop
        actions: root.actions
        selected: root.selected
        worn: root.worn
        opened: root.inner
        opensLeft: root.innerLeft
        sized: root.sized
        widest: root.rightEdge - root.leftEdge

        onHovered: index => root.hoverMain(index)
        onUnhovered: index => {
            if (root.selected === index && root.inner !== index)
                root.selected = -1;
        }
        onClicked: index => {
            root.choose(index);
            root.deep = false;
            root.activate(index);
        }
    }

    ActionMenu {
        id: sub

        visible: root.inner >= 0 && !root.innerPane
        x: root.innerX
        y: root.innerY
        width: implicitWidth
        height: implicitHeight

        backdrop: root.backdrop
        actions: root.innerActions
        selected: root.innerSelected
        sized: root.sized
        widest: root.rightEdge - root.leftEdge

        onHovered: index => root.hoverInner(index)
        onClicked: index => {
            root.hoverInner(index);
            root.run(root.innerActions[index]);
        }
    }

    GlassPanel {
        id: paneHost

        visible: !!root.innerPane
        x: root.innerX
        y: root.innerY
        width: paneLoader.item ? paneLoader.item.implicitWidth + main.gap * 2 : 0
        height: paneLoader.item ? paneLoader.item.implicitHeight + main.gap * 2 : 0
        radius: main.groupRadius
        solid: Appearance.opacity.menu
        backdrop: root.backdrop

        MouseArea {
            anchors.fill: parent
            Accessible.ignored: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
        }

        HoverHandler {
            onHoveredChanged: if (hovered)
                root.hoverPane()
        }

        Loader {
            id: paneLoader

            x: main.gap
            y: main.gap
            active: !!root.readyPane
            sourceComponent: root.innerPane ?? root.readyPane
        }
    }

    Column {
        id: probes

        visible: false

        Repeater {
            model: root.nesting

            ActionMenu {
                required property var modelData

                actions: modelData.children
                sized: root.sized
                widest: root.rightEdge - root.leftEdge
            }
        }
    }
}
