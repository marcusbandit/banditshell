pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "placement.js" as Placement
import "../../services/widget-options.js" as Options

Item {
    id: root

    required property string key
    required property string output
    required property GlassSource backdrop
    property rect area: Qt.rect(0, 0, 0, 0)
    property real gap: Appearance.padding.large
    property var grid: Placement.grid(root.area, Appearance.padding.huge, root.gap)
    property var neighbours: []
    property var heights: ({})
    property string fallbackSize: "medium"
    property bool clearByDefault: false
    readonly property bool clearAtRest: DesktopLayout.clearOf(root.key, root.clearByDefault)
    property bool backed: false
    property bool wantsKeys: false
    property bool asked: false
    property var situations: []
    property string situation: ""
    property var samples: ({})
    property var options: []
    readonly property var stored: DesktopLayout.optionsOf(root.key)
    readonly property var chosen: Options.resolve(root.options, root.stored)

    property Component small
    property Component strip
    property Component medium
    property Component large

    readonly property int defaultCells: 15
    readonly property real cardHeight: root.cellsTall(3)
    readonly property real corner: Math.min(Appearance.rounding.large, root.cardHeight / 2)
    readonly property real bezel: Math.min(Appearance.padding.large * 1.25, root.cardHeight * 0.3)
    readonly property var forms: ["small", "strip", "medium", "large"].filter(size => !!root.faceOf(size))

    property bool expanded: false
    property bool dragging: false
    property bool dragged: false
    property point grabAt: Qt.point(0, 0)
    property point dragTo: Qt.point(0, 0)
    property real restHeight: 0
    property real restWidth: 0

    readonly property string restChoice: Placement.restOf(DesktopLayout.sizes, root.key, root.situations, root.situation, root.fallbackSize, root.forms)
    readonly property bool hiddenNow: root.restChoice === "hidden"
    readonly property string rest: root.hiddenNow ? Placement.validSize(DesktopLayout.sizeOf(root.key, root.fallbackSize), root.fallbackSize, root.forms) : root.restChoice
    readonly property string opens: Placement.validSize(DesktopLayout.opensOf(root.key), "large", root.forms)
    readonly property string form: root.expanded ? root.opens : root.rest
    readonly property bool hovered: hover.hovered
    readonly property bool held: grip.pressed || root.dragging
    readonly property bool lifted: root.form !== root.rest || root.dragging
    readonly property var saved: DesktopLayout.homeOf(root.output, root.key)
    readonly property var home: Placement.snapPlace(Placement.isPlace(root.saved) ? root.saved : Placement.stacked(root.key, root.heights, root.gap), root.grid)
    readonly property var shifted: DesktopLayout.shiftOf(root.output, root.key)
    readonly property var place: Placement.isPlace(root.shifted) ? Placement.snapPlace(root.shifted, root.grid) : root.home
    property var lastPlace: null
    readonly property Item shown: root.viewOf(root.form).item
    readonly property real shownHeight: root.shown ? root.shown.implicitHeight : 0
    readonly property real shownWidth: root.shown ? root.shown.implicitWidth : 0
    readonly property var box: Placement.boxOf(root.shownWidth, root.shownHeight, root.grid)
    readonly property var restBox: Placement.boxOf(root.restWidth, root.restHeight, root.grid)
    readonly property var restSpot: Placement.topLeft(root.place, root.restBox.width, root.restBox.height, root.area)
    readonly property rect restRect: Qt.rect(root.restSpot.x, root.restSpot.y, root.restBox.width, root.restBox.height)
    readonly property var homeSpot: Placement.topLeft(root.home, root.restBox.width, root.restBox.height, root.area)
    readonly property rect homeRect: Qt.rect(root.homeSpot.x, root.homeSpot.y, root.restBox.width, root.restBox.height)
    readonly property var opening: root.expanded && root.restHeight > 0 && root.shownHeight > 0 && root.shown === root.viewOf(root.opens).item ? Placement.opening(root.restRect, root.place, root.box.width, root.box.height, root.neighbours, root.area) : null
    readonly property real room: root.restHeight > 0 ? Placement.roomOf(root.place, root.restRect, root.area, root.neighbours, root.grid.gap) : 0
    readonly property bool resting: !root.expanded && wide.settled && tall.settled
    property bool turned: false
    readonly property bool overlaid: root.expanded || root.turned
    property string turnedSide: "left"
    property string turnedEdge: "top"
    readonly property string side: root.turned ? root.turnedSide : root.place.side
    readonly property string edge: root.turned ? root.turnedEdge : root.place.edge
    readonly property var spot: ({
            x: Placement.clamp(root.side === "right" ? root.restRect.x + root.restRect.width - root.width : root.restRect.x, root.area.x, Math.max(root.area.x, root.area.x + root.area.width - root.width)),
            y: Placement.clamp(root.edge === "bottom" ? root.restRect.y + root.restRect.height - root.height : root.restRect.y, root.area.y, Math.max(root.area.y, root.area.y + root.area.height - root.height))
        })
    readonly property var landing: root.dragging ? Placement.freeSpot(root.dragTo.x, root.dragTo.y, root.restBox.width, root.restBox.height, root.neighbours, root.grid) : root.restSpot
    readonly property Item badge: badgeButton.visible ? badgeButton : null

    signal opened
    signal closing
    signal tapped(real x, real y)
    signal moved
    signal menuAsked(real x, real y)

    function cellsWide(count: real): real {
        return Placement.cellSpan(count, root.grid.px, root.grid.gap);
    }

    function cellsTall(count: real): real {
        return Placement.cellSpan(count, root.grid.py, root.grid.gap);
    }

    function viewOf(size: string): Item {
        return size === "small" ? smallView : size === "strip" ? stripView : size === "large" ? largeView : mediumView;
    }

    function faceOf(size: string): Component {
        return size === "small" ? root.small : size === "strip" ? root.strip : size === "large" ? root.large : root.medium;
    }

    function toggle(): void {
        if (!root.expanded && root.opens === root.rest)
            return;
        root.expanded = !root.expanded;
        if (root.expanded)
            root.opened();
    }

    function close(): void {
        root.closing();
        root.expanded = false;
        root.wantsKeys = false;
    }

    function setOption(name: string, value: var): void {
        DesktopLayout.setOption(root.key, name, value);
    }

    function sampleIn(situation: string): var {
        return root.samples[situation] ?? root.samples[""] ?? null;
    }

    function restIn(situation: string): string {
        return Placement.restOf(DesktopLayout.sizes, root.key, root.situations, situation, root.fallbackSize, root.forms);
    }

    function setRest(size: string): void {
        DesktopLayout.resize(Placement.sizeKey(root.key, root.situations, root.situation), size);
    }

    function setRestIn(situation: string, size: string): void {
        DesktopLayout.resize(Placement.sizeKey(root.key, root.situations, situation), size);
    }

    function pin(): void {
        root.setRest(root.form);
        root.close();
        root.moved();
    }

    function noteRest(): void {
        if (root.form === root.rest && root.shownHeight > 0 && root.shown) {
            root.restHeight = root.shownHeight;
            root.restWidth = root.shown.implicitWidth;
        }
    }

    function placeFor(x: real, y: real): var {
        return Placement.placeAt(x, y, root.restBox.width, root.restBox.height, root.area, root.home);
    }

    function glide(): void {
        const before = root.lastPlace;
        root.lastPlace = root.place;
        if (!before || !DesktopLayout.loaded || root.dragging || !root.visible || !(root.restHeight > 0))
            return;
        const from = Placement.topLeft(before, root.restBox.width, root.restBox.height, root.area);
        const to = Placement.topLeft(root.place, root.restBox.width, root.restBox.height, root.area);
        slideX.value += from.x - to.x;
        slideY.value += from.y - to.y;
    }

    function moveTo(x: real, y: real): void {
        DesktopLayout.place(root.output, root.key, Placement.placeAt(x, y, root.restBox.width, root.restBox.height, root.area));
    }

    function drop(): void {
        const to = root.landing;
        if (root.expanded) {
            root.turnedSide = "left";
            root.turnedEdge = "top";
            root.turned = true;
        }
        slideX.value = root.dragTo.x - (root.expanded ? Placement.clamp(to.x, root.area.x, Math.max(root.area.x, root.area.x + root.area.width - root.width)) : to.x);
        slideY.value = root.dragTo.y - (root.expanded ? Placement.clamp(to.y, root.area.y, Math.max(root.area.y, root.area.y + root.area.height - root.height)) : to.y);
        root.moveTo(to.x, to.y);
        root.dragging = false;
        root.moved();
    }

    onVisibleChanged: if (!root.visible)
        root.close()
    onOpeningChanged: if (root.opening && !root.turned) {
        root.turnedSide = root.opening.side;
        root.turnedEdge = root.opening.edge;
        root.turned = true;
    }
    onRestingChanged: if (root.resting)
        root.turned = false
    onPlaceChanged: root.glide()
    onShownHeightChanged: root.noteRest()
    onShownWidthChanged: root.noteRest()
    onFormChanged: root.noteRest()
    onRestChanged: root.noteRest()

    x: root.dragging ? root.dragTo.x : root.spot.x + slideX.value
    y: root.dragging ? root.dragTo.y : root.spot.y + slideY.value
    width: wide.value
    height: tall.value
    z: root.dragging ? 30 : root.overlaid ? 20 : root.lifted ? 10 : 0

    Follow {
        id: slideX

        speed: Appearance.animation.settleSpeed
        epsilon: 0.5
    }

    Follow {
        id: slideY

        speed: Appearance.animation.settleSpeed
        epsilon: 0.5
    }

    Follow {
        id: wide

        target: root.box.width
        speed: Appearance.animation.revealSpeed
        epsilon: 0.5
        onTargetChanged: if (wide.value <= 0)
            wide.snap()
    }

    Follow {
        id: tall

        target: root.box.height
        speed: Appearance.animation.revealSpeed
        epsilon: 0.5
        onTargetChanged: if (tall.value <= 0)
            tall.snap()
    }

    Follow {
        id: raised

        target: root.expanded || root.dragging ? 1 : root.lifted ? 0.6 : hover.hovered || root.asked ? 0.25 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    Follow {
        id: backing

        target: root.backed ? 1 : 0
        speed: Appearance.animation.settleSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    Glass {
        anchors.fill: parent
        backdrop: root.backdrop
        origin: Qt.point(root.x, root.y)
        radius: root.corner
        bezel: Math.min(root.bezel, Math.min(root.width, root.height) * 0.3)
        opacity: root.clearAtRest ? Math.min(1, Math.max(raised.value / 0.25, backing.value)) : 1
        frosting: (root.expanded ? 1 : 0.85) * raised.value
        sheen: 0.14 + 0.1 * raised.value
        lift: 0.025 + 0.035 * raised.value
        ceiling: 0.5 - 0.15 * raised.value
        saturation: 0.9 - 0.2 * raised.value
    }

    MouseArea {
        id: grip

        property point pressAt: Qt.point(0, 0)

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: m => {
            if (m.button !== Qt.LeftButton)
                return;
            root.dragged = false;
            grip.pressAt = grip.mapToItem(root.parent, m.x, m.y);
            root.grabAt = Qt.point(grip.pressAt.x - root.x, grip.pressAt.y - root.y);
        }

        onPositionChanged: m => {
            if (!(grip.pressedButtons & Qt.LeftButton))
                return;
            const at = grip.mapToItem(root.parent, m.x, m.y);
            if (!root.dragging && Math.hypot(at.x - grip.pressAt.x, at.y - grip.pressAt.y) < Appearance.padding.small)
                return;
            root.dragging = true;
            root.dragged = true;
            root.dragTo = Qt.point(at.x - root.grabAt.x, at.y - root.grabAt.y);
        }

        onReleased: m => {
            if (m.button === Qt.LeftButton && root.dragging)
                root.drop();
        }

        onCanceled: {
            if (root.dragging)
                root.drop();
        }

        onClicked: m => {
            if (m.button === Qt.RightButton) {
                const at = grip.mapToItem(root.parent, m.x, m.y);
                root.menuAsked(at.x, at.y);
            } else if (!root.dragged) {
                root.tapped(m.x, m.y);
                root.toggle();
            }
        }
    }

    HoverHandler {
        id: hover
    }

    Item {
        anchors.fill: parent
        clip: true

        FormView {
            id: smallView

            name: "small"
            face: root.small
        }

        FormView {
            id: stripView

            name: "strip"
            face: root.strip
        }

        FormView {
            id: mediumView

            name: "medium"
            face: root.medium
        }

        FormView {
            id: largeView

            name: "large"
            face: root.large
        }
    }

    Item {
        id: badgeButton

        readonly property bool leftSide: Placement.badgeSide({
            side: root.side
        }) === "left"

        width: Math.round(Appearance.font.iconSize * 1.6)
        height: badgeButton.width
        x: badgeButton.leftSide ? -Math.round(badgeButton.width / 3) : root.width - Math.round(badgeButton.width * 2 / 3)
        y: -Math.round(badgeButton.height / 3)
        visible: badgeFade.value > 0.002
        opacity: badgeFade.value

        Follow {
            id: badgeFade

            target: root.form !== root.rest && !root.dragging ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        Glass {
            anchors.fill: parent
            backdrop: root.backdrop
            origin: Qt.point(root.x + badgeButton.x, root.y + badgeButton.y)
            radius: badgeButton.width / 2
            power: 2
            frosting: 1
            sheen: badgeHover.hovered ? 0.35 : 0.22
            lift: badgeHover.hovered ? 0.12 : 0.07
            ceiling: 0.3
        }

        Icon {
            anchors.centerIn: parent
            name: "push_pin"
            size: Appearance.icon.small
            fill: badgeHover.hovered ? 1 : 0
            color: Appearance.colour.text
        }

        HoverHandler {
            id: badgeHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pin()
        }

        FloatingTooltip {
            text: "Keep this size"
            shown: badgeHover.hovered
        }
    }

    component FormView: Item {
        id: view

        required property string name
        property Component face

        readonly property bool current: root.form === view.name
        readonly property Item item: loader.item
        readonly property var box: Placement.boxOf(view.width, view.height, root.grid)

        width: loader.item ? loader.item.implicitWidth : 0
        height: loader.item ? loader.item.implicitHeight : 0
        x: root.side === "right" ? root.width - view.width - (view.box.width - view.width) / 2 : (view.box.width - view.width) / 2
        y: root.edge === "bottom" ? root.height - view.height - (view.box.height - view.height) / 2 : (view.box.height - view.height) / 2
        opacity: fade.value
        visible: fade.value > 0.002

        Follow {
            id: fade

            target: view.current ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        Loader {
            id: loader

            anchors.fill: parent
            active: view.current || fade.value > 0.002
            sourceComponent: view.face
        }
    }
}
