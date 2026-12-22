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
    property real aside: 0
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
    property bool isBlank: false
    property string editLabel: ""
    property var editFiles: []
    readonly property var stored: DesktopLayout.optionsOf(root.key)
    readonly property var chosen: Options.resolve(root.options, root.stored)

    function inspectData(): var {
        return null;
    }

    property Component small
    property Component strip
    property Component medium
    property Component large

    readonly property int defaultCells: 16
    readonly property real cardHeight: root.cellsTall(3)
    readonly property real corner: Math.min(Appearance.rounding.large, root.cardHeight / 2)
    readonly property real bezel: Math.min(Appearance.padding.large * 1.25, root.cardHeight * 0.3)
    readonly property var forms: ["small", "strip", "medium", "large"].filter(size => !!root.faceOf(size))

    property bool expanded: false
    property bool dragging: false
    property bool dragged: false
    property point grabFraction: Qt.point(0, 0)
    property point pointer: Qt.point(0, 0)
    readonly property point dragTo: Qt.point(root.pointer.x - root.grabFraction.x * root.width, root.pointer.y - root.grabFraction.y * root.height)
    property real restHeight: 0
    property real restWidth: 0
    property bool sizesItself: false
    property var resizableForms: ["small", "strip", "medium", "large"]
    readonly property var natural: Placement.boxOf(root.restWidth, root.restHeight, root.grid)
    property var minSpan: ({
            cols: Math.max(1, Math.round((root.natural.width + root.grid.gap) / root.grid.px)),
            rows: Math.max(1, Math.round((root.natural.height + root.grid.gap) / root.grid.py))
        })
    readonly property bool resizable: !root.hiddenNow && root.resizableForms.indexOf(root.rest) >= 0
    property bool resizing: false
    property var pull: null
    property bool fills: false
    property real fillFloor: 0
    property rect stretched: Qt.rect(0, 0, 0, 0)
    readonly property string spanKey: `${root.key}:${root.rest}`
    readonly property var span: DesktopLayout.spanOf(root.spanKey)
    readonly property bool grown: !root.sizesItself && !!root.reach && root.form === root.rest
    readonly property var reach: root.pull ?? root.span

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
    readonly property var box: root.grownBox(Placement.boxOf(root.shownWidth, root.shownHeight, root.grid), root.form === root.rest)
    readonly property var restBox: root.grownBox(root.natural, true)
    readonly property var restSpot: Placement.topLeft(root.place, root.restBox.width, root.restBox.height, root.area)
    readonly property rect restRect: Qt.rect(root.restSpot.x, root.restSpot.y, root.restBox.width, root.restBox.height)
    readonly property var homeSpot: Placement.topLeft(root.home, root.restBox.width, root.restBox.height, root.area)
    readonly property rect homeRect: Qt.rect(root.homeSpot.x, root.homeSpot.y, root.restBox.width, root.restBox.height)
    readonly property var opening: root.expanded && root.restHeight > 0 && root.shownHeight > 0 && root.shown === root.viewOf(root.opens).item ? Placement.opening(root.restRect, root.place, root.box.width, root.box.height, root.neighbours, root.area) : null
    readonly property real room: root.restHeight > 0 ? Placement.roomOf(root.place, root.restRect, root.area, root.neighbours, root.grid.gap) : 0
    readonly property bool resting: !root.expanded && wide.settled && tall.settled && wideLag.settled && tallLag.settled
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
    readonly property var settled: {
        const at = {
            x: root.landing.x,
            y: root.landing.y,
            width: root.restBox.width,
            height: root.restBox.height
        };
        return root.fills && !root.expanded ? Placement.filled(at, root.neighbours, root.grid, Math.max(root.restBox.height, root.fillFloor)) : at;
    }
    readonly property rect target: root.pull ? Qt.rect(root.pull.x, root.pull.y, root.pull.width, root.pull.height) : root.dragging ? Qt.rect(root.settled.x, root.settled.y, root.settled.width, root.settled.height) : Qt.rect(0, 0, 0, 0)
    readonly property Item editBadge: editBadgeButton.visible ? editBadgeButton : null
    readonly property var editJob: WidgetEditor.activeJobs[root.key] ?? null

    signal opened
    signal closing
    signal tapped(real x, real y)
    signal moved
    signal menuAsked(real x, real y)
    signal editBadgeAsked(real x, real y)

    Accessible.role: Accessible.Pane
    Accessible.name: WidgetEditor.metaFor(root).label
    Accessible.onPressAction: if (grip.enabled)
        root.press(root.width / 2, root.height / 2)

    function press(x: real, y: real): void {
        if (root.resizing) {
            root.resizing = false;
            return;
        }
        root.tapped(x, y);
        root.toggle();
    }

    function cellsWide(count: real): real {
        return Placement.cellSpan(count, root.grid.px, root.grid.gap);
    }

    function restWide(text: real): real {
        return root.reach ? text : Math.max(root.cellsWide(root.defaultCells), text);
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
        root.resizing = false;
    }

    function startResize(): void {
        root.expanded = false;
        root.resizing = root.resizable;
    }

    function grownBox(b: var, atRest: bool): var {
        if (root.sizesItself || !atRest || !root.reach)
            return b;
        return {
            width: Math.max(b.width, root.cellsWide(root.reach.cols)),
            height: Math.max(b.height, root.cellsTall(root.reach.rows))
        };
    }

    function fitSpace(): void {
        DesktopLayout.clearSpan(root.spanKey);
        root.moved();
    }

    function pulled(start: var, dx: real, dy: real, edges: var): var {
        const g = root.grid;
        const lastCol = Math.max(1, Math.round((g.width + g.gap) / g.px));
        const lastRow = Math.max(1, Math.round((g.height + g.gap) / g.py));
        const minCols = Math.min(lastCol, root.minSpan.cols);
        const minRows = Math.min(lastRow, root.minSpan.rows);
        let c0 = Math.round((start.x - g.x) / g.px);
        let c1 = Math.round((start.x + start.width + g.gap - g.x) / g.px);
        let r0 = Math.round((start.y - g.y) / g.py);
        let r1 = Math.round((start.y + start.height + g.gap - g.y) / g.py);
        if (edges.left)
            c0 = Placement.clamp(Math.round((start.x + dx - g.x) / g.px), 0, c1 - minCols);
        if (edges.right)
            c1 = Placement.clamp(Math.round((start.x + start.width + dx + g.gap - g.x) / g.px), c0 + minCols, lastCol);
        if (edges.top)
            r0 = Placement.clamp(Math.round((start.y + dy - g.y) / g.py), 0, r1 - minRows);
        if (edges.bottom)
            r1 = Placement.clamp(Math.round((start.y + start.height + dy + g.gap - g.y) / g.py), r0 + minRows, lastRow);
        return {
            cols: c1 - c0,
            rows: r1 - r0,
            x: g.x + c0 * g.px,
            y: g.y + r0 * g.py,
            width: (c1 - c0) * g.px - g.gap,
            height: (r1 - r0) * g.py - g.gap
        };
    }

    function letGo(): void {
        const to = root.pull;
        if (!to)
            return;
        const from = root.stretched;
        DesktopLayout.setSpan(root.spanKey, to.cols, to.rows);
        DesktopLayout.place(root.output, root.key, Placement.placeAt(to.x, to.y, to.width, to.height, root.area));
        root.pull = null;
        wide.value = from.width;
        wideLag.value = from.width;
        tall.value = from.height;
        tallLag.value = from.height;
        slideX.value = from.x - root.spot.x;
        slideXLag.value = slideX.value;
        slideY.value = from.y - root.spot.y;
        slideYLag.value = slideY.value;
        root.moved();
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
        slideXLag.value += from.x - to.x;
        slideY.value += from.y - to.y;
        slideYLag.value += from.y - to.y;
    }

    function moveTo(x: real, y: real): void {
        DesktopLayout.place(root.output, root.key, Placement.placeAt(x, y, root.restBox.width, root.restBox.height, root.area));
    }

    function drop(): void {
        const to = root.dragging ? root.settled : root.landing;
        const filling = root.fills && !root.expanded;
        if (root.expanded) {
            root.turnedSide = "left";
            root.turnedEdge = "top";
            root.turned = true;
        }
        slideX.value = root.dragTo.x - (root.expanded ? Placement.clamp(to.x, root.area.x, Math.max(root.area.x, root.area.x + root.area.width - root.width)) : to.x);
        slideY.value = root.dragTo.y - (root.expanded ? Placement.clamp(to.y, root.area.y, Math.max(root.area.y, root.area.y + root.area.height - root.height)) : to.y);
        slideXLag.value = slideX.value;
        slideYLag.value = slideY.value;
        if (filling) {
            const free = Placement.placeAt(to.x, to.y, to.width, to.height, root.area);
            DesktopLayout.place(root.output, root.key, Placement.placeAt(to.x, to.y, to.width, to.height, root.area, {
                side: free.side,
                edge: "top"
            }));
        } else {
            root.moveTo(to.x, to.y);
        }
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

    x: root.pull ? root.stretched.x : root.dragging ? root.dragTo.x : root.spot.x + slideXLag.value + stepped.value
    y: root.pull ? root.stretched.y : root.dragging ? root.dragTo.y : root.spot.y + slideYLag.value
    width: root.pull ? root.stretched.width : wideLag.value
    height: root.pull ? root.stretched.height : tallLag.value
    z: root.dragging || root.pull ? 30 : root.resizing ? 25 : root.overlaid ? 20 : root.lifted ? 10 : 0

    Follow {
        id: stepped

        target: root.aside
        speed: Appearance.animation.settleSpeed
        epsilon: 0.5
    }

    Follow {
        id: slideX

        speed: Appearance.animation.revealSpeed * 0.75
        epsilon: 0.5
    }

    Follow {
        id: slideY

        speed: Appearance.animation.revealSpeed * 0.75
        epsilon: 0.5
    }

    Follow {
        id: slideXLag

        target: slideX.value
        speed: Appearance.animation.revealSpeed * 0.75
        epsilon: 0.5
    }

    Follow {
        id: slideYLag

        target: slideY.value
        speed: Appearance.animation.revealSpeed * 0.75
        epsilon: 0.5
    }

    Follow {
        id: wideLag

        target: wide.value
        speed: Appearance.animation.revealSpeed * 0.85
        epsilon: 0.5
    }

    Follow {
        id: tallLag

        target: tall.value
        speed: Appearance.animation.revealSpeed * 0.85
        epsilon: 0.5
    }

    Follow {
        id: wide

        target: root.box.width
        speed: Appearance.animation.revealSpeed * 0.85
        epsilon: 0.5
        onTargetChanged: if (wide.value <= 0) {
            wide.snap();
            wideLag.snap();
        }
    }

    Follow {
        id: tall

        target: root.box.height
        speed: Appearance.animation.revealSpeed * 0.85
        epsilon: 0.5
        onTargetChanged: if (tall.value <= 0) {
            tall.snap();
            tallLag.snap();
        }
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
        property point latest: Qt.point(0, 0)

        Accessible.ignored: true

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: m => {
            if (m.button !== Qt.LeftButton)
                return;
            root.dragged = false;
            grip.pressAt = grip.mapToItem(root.parent, m.x, m.y);
            root.grabFraction = Qt.point(root.width > 0 ? (grip.pressAt.x - root.x) / root.width : 0, root.height > 0 ? (grip.pressAt.y - root.y) / root.height : 0);
        }

        onPositionChanged: m => {
            if (!(grip.pressedButtons & Qt.LeftButton))
                return;
            const at = grip.mapToItem(root.parent, m.x, m.y);
            if (!root.dragging && Math.hypot(at.x - grip.pressAt.x, at.y - grip.pressAt.y) < Appearance.padding.small)
                return;
            grip.latest = at;
            if (!root.dragging)
                root.pointer = at;
            root.dragging = true;
            root.dragged = true;
        }

        onReleased: m => {
            if (m.button === Qt.LeftButton && root.dragging) {
                root.pointer = grip.latest;
                root.drop();
            }
        }

        onCanceled: {
            if (root.dragging)
                root.drop();
        }

        onClicked: m => {
            if (m.button === Qt.RightButton) {
                const at = grip.mapToItem(root.parent, m.x, m.y);
                root.menuAsked(at.x, at.y);
            } else if (root.resizing || !root.dragged) {
                root.press(m.x, m.y);
            }
        }
    }

    FrameAnimation {
        running: root.dragging
        onTriggered: if (root.pointer.x !== grip.latest.x || root.pointer.y !== grip.latest.y)
            root.pointer = grip.latest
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
        id: frame

        readonly property real ring: 2
        readonly property real dot: Math.round(Appearance.font.iconSize * 0.7)
        readonly property real band: Math.round(Appearance.font.iconSize * 1.1)
        anchors.fill: parent
        visible: frameFade.value > 0.002
        opacity: frameFade.value

        Follow {
            id: frameFade

            target: root.resizing || root.dragging ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        SquircleRect {
            anchors.fill: parent
            anchors.margins: -frame.ring
            radius: root.corner + frame.ring
            strokeWidth: frame.ring * 2
            stroke: Appearance.colour.ink
        }

        SquircleRect {
            anchors.fill: parent
            radius: root.corner
            strokeWidth: frame.ring
            stroke: Appearance.colour.paper
        }

        Handle {
            edges: ({
                    left: true
                })
            x: -width / 2
            y: 0
            width: frame.band
            height: frame.height
        }

        Handle {
            edges: ({
                    right: true
                })
            x: frame.width - width / 2
            y: 0
            width: frame.band
            height: frame.height
        }

        Handle {
            edges: ({
                    top: true
                })
            x: 0
            y: -height / 2
            width: frame.width
            height: frame.band
        }

        Handle {
            edges: ({
                    bottom: true
                })
            x: 0
            y: frame.height - height / 2
            width: frame.width
            height: frame.band
        }
    }

    component Handle: MouseArea {
        id: handle

        required property var edges
        readonly property bool across: !!(handle.edges.left || handle.edges.right)
        property rect start: Qt.rect(0, 0, 0, 0)
        property point pressAt: Qt.point(0, 0)

        Accessible.ignored: true

        enabled: root.resizing
        visible: root.resizing
        cursorShape: handle.across ? Qt.SizeHorCursor : Qt.SizeVerCursor
        preventStealing: true

        onPressed: m => {
            handle.pressAt = handle.mapToItem(root.parent, m.x, m.y);
            handle.start = Qt.rect(root.x, root.y, root.width, root.height);
            root.stretched = handle.start;
            root.pull = root.pulled(handle.start, 0, 0, handle.edges);
        }

        onPositionChanged: m => {
            if (!handle.pressed)
                return;
            const at = handle.mapToItem(root.parent, m.x, m.y);
            const dx = at.x - handle.pressAt.x;
            const dy = at.y - handle.pressAt.y;
            const s = handle.start;
            const next = root.pulled(s, dx, dy, handle.edges);
            const minW = root.cellsWide(root.minSpan.cols);
            const minH = root.cellsTall(root.minSpan.rows);
            let left = s.x, top = s.y, right = s.x + s.width, bottom = s.y + s.height;
            if (handle.edges.left)
                left = Placement.clamp(s.x + dx, root.area.x, right - minW);
            if (handle.edges.right)
                right = Placement.clamp(right + dx, left + minW, root.area.x + root.area.width);
            if (handle.edges.top)
                top = Placement.clamp(s.y + dy, root.area.y, bottom - minH);
            if (handle.edges.bottom)
                bottom = Placement.clamp(bottom + dy, top + minH, root.area.y + root.area.height);
            root.stretched = Qt.rect(left, top, right - left, bottom - top);
            root.pull = next;
        }

        onReleased: root.letGo()
        onCanceled: root.letGo()

        SquircleRect {
            anchors.centerIn: parent
            width: handle.across ? frame.dot * 0.55 : frame.dot * 1.8
            height: handle.across ? frame.dot * 1.8 : frame.dot * 0.55
            pill: "object"
            color: Appearance.colour.paper
            strokeWidth: frame.ring
            stroke: Appearance.colour.ink
        }
    }

    Item {
        id: badgeButton

        Accessible.role: Accessible.Button
        Accessible.name: "Keep this size"
        Accessible.onPressAction: if (badgeButton.enabled && badgeButton.visible)
            root.pin()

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

    Item {
        id: editBadgeButton

        readonly property string status: root.editJob?.status ?? ""
        readonly property bool shown: editBadgeButton.status !== "" && !root.dragging
        readonly property bool leftSide: Placement.badgeSide({
            side: root.side
        }) === "left"
        readonly property real baseSize: Math.round(Appearance.font.iconSize * 1.6)
        readonly property real shift: badgeButton.visible ? badgeButton.width + Appearance.padding.small : 0
        readonly property color dotTone: root.editJob?.targetId === "claude" ? Appearance.colour.providerClaude : root.editJob?.targetId === "gemini" ? Appearance.colour.providerAntigravity : Appearance.colour.text

        property real pulse: 0

        readonly property string words: {
            if (editBadgeButton.status === "working")
                return `${root.editJob?.targetName || "Agent"} is editing`;
            if (editBadgeButton.status === "question") {
                const count = root.editJob?.questions?.length ?? 0;
                return count > 1 ? `${count} questions` : "Question";
            }
            if (editBadgeButton.status === "done")
                return "Edit finished";
            if (editBadgeButton.status === "failed")
                return "Edit failed";
            return "";
        }

        Accessible.role: Accessible.Button
        Accessible.name: editBadgeButton.words
        Accessible.onPressAction: if (editBadgeButton.enabled && editBadgeButton.visible)
            editBadgeButton.press()

        function press(): void {
            if (editBadgeButton.status === "question" || editBadgeButton.status === "failed") {
                const at = editBadgeButton.mapToItem(root.parent, editBadgeButton.width / 2, editBadgeButton.height);
                root.editBadgeAsked(at.x, at.y);
            } else if (editBadgeButton.status === "working" && root.editJob?.link) {
                WidgetEditor.openThread(root.key);
            } else {
                WidgetEditor.dismissJob(root.key);
            }
        }

        width: editBadgeButton.status === "working" ? Math.round(editBadgeButton.baseSize * 1.45) : editBadgeButton.baseSize
        height: editBadgeButton.baseSize
        x: editBadgeButton.leftSide ? -Math.round(editBadgeButton.baseSize / 3) + editBadgeButton.shift : root.width - editBadgeButton.width + Math.round(editBadgeButton.baseSize / 3) - editBadgeButton.shift
        y: -Math.round(editBadgeButton.height / 3)
        visible: editFade.value > 0.002
        opacity: editFade.value

        Follow {
            id: editFade

            target: editBadgeButton.shown ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        NumberAnimation on pulse {
            from: 0
            to: Math.PI * 2
            duration: 1200
            loops: Animation.Infinite
            running: root.enabled && editBadgeButton.visible && (editBadgeButton.status === "working" || editBadgeButton.status === "question")
        }

        Glass {
            anchors.fill: parent
            backdrop: root.backdrop
            origin: Qt.point(root.x + editBadgeButton.x, root.y + editBadgeButton.y)
            radius: editBadgeButton.height / 2
            power: 2
            frosting: 1
            sheen: editHover.hovered ? 0.35 : 0.22
            lift: editHover.hovered ? 0.12 : 0.07
            ceiling: 0.3
        }

        SquircleRect {
            visible: editBadgeButton.status === "question"
            anchors.fill: parent
            anchors.margins: 2
            pill: "object"
            color: Appearance.colour.chosen
            opacity: 0.85 + 0.15 * Math.sin(editBadgeButton.pulse)
        }

        Row {
            visible: editBadgeButton.status === "working"
            anchors.centerIn: parent
            spacing: Math.max(3, Math.round(editBadgeButton.height * 0.14))

            Repeater {
                model: 3

                SquircleRect {
                    id: dot

                    required property int index

                    readonly property real wave: 0.5 + 0.5 * Math.sin(editBadgeButton.pulse - dot.index * 1.05)

                    width: Math.max(4, Math.round(editBadgeButton.height * 0.17))
                    height: dot.width
                    pill: "object"
                    color: editBadgeButton.dotTone
                    opacity: 0.35 + 0.65 * dot.wave
                    transform: Translate {
                        y: -2.2 * dot.wave
                    }
                }
            }
        }

        Icon {
            visible: editBadgeButton.status === "question"
            anchors.centerIn: parent
            name: "question_mark"
            size: Appearance.icon.small
            color: Appearance.colour.onChosen
        }

        Icon {
            visible: editBadgeButton.status === "done"
            anchors.centerIn: parent
            name: "check"
            size: Appearance.icon.small
            color: Appearance.colour.text
        }

        Icon {
            visible: editBadgeButton.status === "failed"
            anchors.centerIn: parent
            name: "error_outline"
            size: Appearance.icon.small
            color: Appearance.colour.alarm
        }

        HoverHandler {
            id: editHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: editBadgeButton.press()
        }

        FloatingTooltip {
            text: editBadgeButton.words + (editBadgeButton.status === "working" ? "..." : editBadgeButton.status === "question" ? " - click to answer" : editBadgeButton.status === "failed" ? " - click to try again" : "")
            shown: editHover.hovered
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
        x: root.grown && view.current ? Math.round((root.width - view.width) / 2) : root.side === "right" ? root.width - view.width - (view.box.width - view.width) / 2 : (view.box.width - view.width) / 2
        y: root.grown && view.current ? Math.round((root.height - view.height) / 2) : root.edge === "bottom" ? root.height - view.height - (view.box.height - view.height) / 2 : (view.box.height - view.height) / 2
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
