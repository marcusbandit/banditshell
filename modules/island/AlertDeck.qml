pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.notifications
import qs.services
import "deck-layout.js" as Layout

Item {
    id: root

    property var entries: []

    property var groups: null
    property var unfolded: []
    property var folding: []
    property bool unseen: false
    property bool warm: false

    readonly property bool grouped: root.groups !== null
    readonly property var plan: Layout.plan(root.groups, root.entries, root.unfolded, root.folding, root.spare)
    readonly property var cards: root.plan.rows.filter(row => !row.shut).map(row => row.entry)
    readonly property int spare: root.warm ? 12 : 0
    property var stoked: null
    property var pinned: []

    property real fanned: 0

    property real maxHeight: 100000

    property bool footed: true
    property bool footedAlone: false

    property real contentLead: -1

    property bool liftsAway: true

    property bool clearQuiet: false

    property bool briefRest: false
    property var opened: null
    property var scroller: null
    property real viewFrom: 0
    property real viewSpan: 0
    property bool hideMarks: false
    property bool tileless: false
    property bool fades: true
    property bool threads: false
    property real messageReveal: 1
    property bool joinedTop: false
    property Item cutSlot: null
    property real cutRound: -1
    property bool joinedBottom: false
    property var openThreads: []

    signal threadToggled(string key)

    signal dismissed(var entry)
    signal kept(var entry)
    signal history
    signal advanced(bool forward, int count, var previous)
    signal lifted
    signal expandAsked(var entry)
    signal collapseAsked(var entry)

    readonly property real shuffleSpeed: Appearance.animation.revealSpeed * 0.45
    readonly property real notch: Appearance.font.line.small * 4
    readonly property int sweepStep: 20

    property var clearing: []
    property var swept: []
    property bool sweeping: false

    function groupOf(entry: var): var {
        return root.grouped ? root.groups.find(g => g.entries.includes(entry)) ?? null : null;
    }

    function toggle(group: var): void {
        if (!group)
            return;
        if (root.unfolded.includes(group.key)) {
            root.folding = [...root.folding.filter(k => k !== group.key), group.key];
            root.unfolded = root.unfolded.filter(k => k !== group.key);
        } else {
            root.unfolded = [...root.unfolded, group.key];
            root.folding = root.folding.filter(k => k !== group.key);
        }
    }

    function foldAll(): void {
        root.unfolded = [];
        root.folding = [];
    }

    function part(entry: var, keep: bool): void {
        const group = root.groupOf(entry);
        const all = group && group.entries[0] === entry && !root.unfolded.includes(group.key) ? group.entries : [entry];
        for (const e of all) {
            if (keep)
                root.kept(e);
            else
                root.dismissed(e);
        }
    }

    function slotFor(entry: var): Item {
        return root.slotByEntry.get(entry) ?? null;
    }

    function flick(entry: var, direction: int): void {
        if (!entry || entry.leaving)
            return;
        const slot = root.slotFor(entry);
        if (slot)
            slot.fling(direction);
        else
            root.part(entry, false);
    }

    function dismissFront(direction: int): void {
        root.flick(root.front, direction);
    }

    function clearAll(only: var): void {
        const all = root.standing.filter(e => !only || only.includes(e));
        if (all.length === 0)
            return;
        root.swept = all;
        root.sweeping = true;
        const shown = [];
        for (const e of all) {
            const slot = root.slotFor(e);
            if (slot?.onScreen)
                shown.push(slot);
            else
                root.part(e, false);
        }
        shown.sort((a, b) => a.y - b.y);
        root.clearing = shown.map(s => s.modelData);
        clear.restart();
    }

    function scrollBy(by: real): void {
        if (root.scrollMax <= 0 || root.fanned < 0.5)
            return;
        scroll.target = Math.max(0, Math.min(root.scrollMax, Math.min(scroll.target, root.scrollMax) - by));
        scroll.snap();
    }

    property real lift: 0
    property var liftedAway: []

    readonly property real naturalView: root.foldedHeight + (root.spreadHeight - root.foldedHeight) * root.fanned
    readonly property real liftTravel: Math.max(1, root.naturalView + root.footerHeight * footing.value)
    readonly property real raised: rise.value
    readonly property real liftFade: 1 - Math.min(1, Math.max(0, root.raised) / root.liftTravel)
    readonly property real giveRoom: Appearance.padding.huge * 2

    function give(reach: real): real {
        const k = Config.values.control.dragResistance;
        const m = Math.abs(reach);
        const given = root.giveRoom * (1 - 1 / (1 + m * k / root.giveRoom));
        return reach < 0 ? -given : given;
    }

    function ungive(raised: real): real {
        const k = Math.max(0.01, Config.values.control.dragResistance);
        const m = Math.min(Math.abs(raised), root.giveRoom * 0.99);
        const reach = root.giveRoom * (1 / (1 - m / root.giveRoom) - 1) / k;
        return raised < 0 ? -reach : reach;
    }

    function holdLift(): void {
        rise.hold(root.lift >= 0 && root.liftsAway ? root.lift : root.give(root.lift));
    }

    function dragBy(by: real): void {
        if (!rise.held)
            root.lift = rise.value >= 0 && root.liftsAway ? rise.value : root.ungive(rise.value);
        const canScroll = root.scrollMax > 0 && root.fanned >= 0.5;
        let rest = Math.abs(by);
        if (by < 0) {
            if (root.lift < 0) {
                const used = Math.min(-root.lift, rest);
                root.lift += used;
                rest -= used;
            }
            if (rest > 0 && canScroll && root.lift >= 0) {
                const from = Math.min(scroll.target, root.scrollMax);
                const used = Math.min(root.scrollMax - from, rest);
                if (used > 0) {
                    scroll.target = from + used;
                    scroll.snap();
                    rest -= used;
                }
            }
            root.lift += rest;
        } else if (by > 0) {
            if (root.lift > 0) {
                const used = Math.min(root.lift, rest);
                root.lift -= used;
                rest -= used;
            }
            if (rest > 0 && canScroll && root.lift <= 0) {
                const from = Math.min(scroll.target, root.scrollMax);
                const used = Math.min(from, rest);
                if (used > 0) {
                    scroll.target = from - used;
                    scroll.snap();
                    rest -= used;
                }
            }
            root.lift -= rest;
        }
        if (root.lift !== 0 || rise.held)
            root.holdLift();
    }

    function letGo(): void {
        if (rise.held && !root.handling)
            root.dragEnd(0);
    }

    onHandlingChanged: if (!root.handling)
        Qt.callLater(root.letGo)

    function dragEnd(speed: real): void {
        if (!rise.held) {
            root.scrollGlide(speed);
            return;
        }
        const up = root.lift > 0;
        const thrown = speed < -root.throwSpeed && root.lift > Config.values.control.dragThreshold;
        const gone = up && !(speed > root.throwSpeed) && (thrown || root.lift > root.liftTravel * Config.values.control.pullCommit);
        rise.target = gone && root.liftsAway ? root.liftTravel : 0;
        rise.release();
        const settledScroll = Math.abs(root.lift) < 0.5;
        root.lift = 0;
        if (settledScroll)
            root.scrollGlide(speed);
        if (gone) {
            if (root.liftsAway)
                root.liftedAway = [...root.standing];
            root.lifted();
        }
    }

    readonly property real throwSpeed: 0.6
    readonly property real tugNear: 0.18
    readonly property real tugFar: 0.06

    function scrollGlide(speed: real): void {
        if (root.scrollMax <= 0 || root.fanned < 0.5)
            return;
        scroll.target = Math.max(0, Math.min(root.scrollMax, Math.min(scroll.target, root.scrollMax) - speed * 260));
    }

    property var outgoing: []
    property var recalled: null

    readonly property var standing: root.cards.filter(e => !e.leaving && !root.outgoing.includes(e))
    readonly property var front: root.standing[0] ?? null
    readonly property var behind: root.standing.slice(1)
    readonly property bool footShown: root.footed && (root.behind.length > 0 || root.footedAlone && !!root.front)

    readonly property int markMax: 3
    readonly property var behindMarks: {
        const seen = [];
        const out = [];
        for (const e of root.behind) {
            const key = e.appName || e.mark || e.summary;
            if (seen.includes(key))
                continue;
            seen.push(key);
            out.push(e);
        }
        return out.slice(0, root.markMax);
    }

    readonly property real footerHeight: clearButton.implicitHeight + Appearance.padding.card
    readonly property real footerShown: footer.height

    property var slotByEntry: new Map()
    property var bodies: new Map()
    property var openings: ({})
    property var knownHeights: ({})
    property var windowed: []
    property int slotted: 0

    property real listHeight: 0
    property real reachList: 0
    property real settledFull: 0
    property real settledReach: 0
    property real foldedHeight: 0
    property real naturalFull: 0
    property var placed: []

    readonly property var frontLead: {
        root.slotted;
        return (root.slotFor(root.front) ?? root.slotFor(root.windowed[0]))?.lead ?? null;
    }

    readonly property real viewMax: Math.max(root.foldedHeight, root.maxHeight - root.footerHeight)

    property real lockedList: 0
    property real lockedView: 0

    readonly property real settledView: Math.min(root.settledFull, root.viewMax)
    readonly property real spreadProgress: Math.abs(root.settledReach - root.lockedList) < 0.5 ? 1 : Math.max(0, Math.min(1, (root.reachList - root.lockedList) / (root.settledReach - root.lockedList)))
    readonly property real spreadHeight: root.scroller ? root.listHeight : Math.min(root.listHeight, root.lockedView + (root.settledView - root.lockedView) * root.spreadProgress)
    readonly property real scrollMax: Math.max(0, root.listHeight - root.spreadHeight)
    readonly property real scrolled: Math.min(scroll.value, root.scrollMax)

    readonly property real fullHeight: Math.min(root.naturalFull, Math.max(0, root.maxHeight - root.footerHeight)) + (root.footShown ? root.footerHeight : 0)

    readonly property bool handling: {
        root.slotted;
        for (let i = 0; i < slots.count; i++)
            if (slots.itemAt(i)?.handling)
                return true;
        return false;
    }

    readonly property real viewTop: root.scroller ? root.viewFrom : root.scrolled
    readonly property real viewFloor: root.scroller ? root.viewFrom + root.viewSpan : root.viewMax + scroll.value
    readonly property real ahead: Appearance.padding.huge * 6

    onViewTopChanged: {
        root.cold = true;
        root.later();
    }
    onViewFloorChanged: root.later()
    onPlanChanged: {
        root.cold = true;
        root.settle();
    }
    onSweepingChanged: root.later()
    onPinnedChanged: root.arrange()

    function later(): void {
        Qt.callLater(root.arrange);
    }

    function pace(): var {
        return {
            travel: Appearance.animation.travelSpeed,
            reveal: Appearance.animation.revealSpeed,
            snap: Appearance.animation.snapSpeed,
            gap: Appearance.padding.small,
            still: Appearance.still
        };
    }

    function settle(): void {
        if (!root.ready)
            return;
        const rows = root.plan.rows;
        const next = new Map();
        const openings = {};
        for (const row of rows) {
            const gap = row.apart ? Appearance.padding.small : 0;
            const body = root.bodies.get(row.entry) ?? {
                height: 0,
                expanded: false,
                collapsedHeight: 0,
                kind: null,
                arrival: root.unseen || row.tucks ? 1 : 0,
                departure: 0,
                gap: { value: gap, velocity: 0, target: gap },
                step: { value: 0, velocity: 0, target: 0 }
            };
            next.set(row.entry, body);
            if (row.group && (row.spread || row.folding)) {
                const key = row.group.key;
                const opening = openings[key] ?? root.openings[key] ?? { value: 0, velocity: 0, target: 0, wanted: 0 };
                opening.wanted = row.spread ? 1 : 0;
                openings[key] = opening;
            }
        }
        root.bodies = next;
        root.openings = openings;
        root.arrange();
        motion.running = true;
    }

    function wanted(): var {
        if (!root.grouped)
            return root.cards;
        const out = [];
        for (const row of root.plan.rows) {
            const slot = root.slotFor(row.entry);
            if (Layout.inside(row, root.bodies.get(row.entry), root.viewTop, root.viewFloor) || slot || row.entry === root.stoked || root.pinned.includes(row.entry))
                out.push(row.entry);
        }
        return out;
    }

    function expandedRow(row: var): bool {
        return row.entry === root.opened || root.threads && row.head && root.openThreads.includes(row.group.key);
    }

    function measure(): void {
        for (const row of root.plan.rows) {
            const body = root.bodies.get(row.entry);
            const slot = root.slotFor(row.entry);
            const kind = Layout.kindOf(row.entry);
            if (slot) {
                body.height = slot.cardHeight;
                body.expanded = !slot.typical;
                if (slot.typical) {
                    body.collapsedHeight = slot.cardHeight;
                    body.kind = kind;
                    root.knownHeights[kind] = slot.cardHeight;
                }
            } else if (!body.expanded || !root.expandedRow(row)) {
                body.height = Layout.unseenHeight(body, kind, root.knownHeights, Appearance.sizes.notificationBadge + Appearance.padding.normal * 2);
            }
        }
    }

    function layOut(): void {
        root.measure();
        const front = root.bodies.get(root.front) ?? root.bodies.get(root.cards[0]);
        root.foldedHeight = front?.height ?? 0;
        const sums = Layout.place(root.plan.rows, root.bodies, root.openings, {
            fanned: root.fanned,
            sweeping: root.sweeping,
            gap: Appearance.padding.small,
            floor: root.viewFloor
        });
        if (Math.abs(sums.settled - root.settledFull) > 0.01) {
            root.lockedView = root.spreadHeight;
            root.lockedList = sums.reach;
        }
        root.reachList = sums.reach;
        root.settledReach = sums.settledReach;
        root.settledFull = sums.settled;
        root.naturalFull = sums.full;
        root.listHeight = sums.list;
    }

    property bool ready: false
    property bool arranging: false

    function arrange(): void {
        if (!root.ready || root.arranging)
            return;
        root.arranging = true;
        try {
            root.settleWindow();
            root.hand();
        } finally {
            root.arranging = false;
        }
        if (root.grouped)
            trim.restart();
    }

    function settleWindow(): void {
        for (let round = 0; round < 3; round++) {
            root.layOut();
            const next = root.wanted();
            if (next.length === root.windowed.length && next.every((e, i) => e === root.windowed[i]))
                return;
            root.windowed = next;
            root.slotted++;
        }
        root.layOut();
    }

    function hand(): void {
        const placed = [];
        for (const row of root.plan.rows) {
            const body = root.bodies.get(row.entry);
            const slot = root.slotFor(row.entry);
            slot?.take(body);
            if (!row.leaving && !row.tucks && body.high > 0.5)
                placed.push({
                    entry: row.entry,
                    item: slot,
                    top: body.top,
                    height: body.high
                });
        }
        root.placed = placed;
    }

    Component.onCompleted: {
        root.ready = true;
        root.settle();
    }

    FrameAnimation {
        id: motion

        onTriggered: {
            const moving = Layout.advance(root.plan.rows, root.bodies, root.openings, root.front, root.pace(), motion.frameTime);
            root.arrange();
            if (moving)
                return;
            motion.running = false;
            const shut = root.folding.filter(k => (root.openings[k]?.value ?? 0) > 0.001);
            if (shut.length !== root.folding.length)
                root.folding = shut;
        }
    }

    Timer {
        id: trim

        interval: 600
        onTriggered: {
            if (motion.running || root.handling)
                return trim.restart();
            const kept = root.plan.rows.filter(row => row.shut || root.nearby(row) || root.pinned.includes(row.entry)).map(row => row.entry).filter(e => root.slotFor(e));
            if (kept.length === root.windowed.length)
                return;
            root.windowed = kept;
            root.slotted++;
        }
    }

    Timer {
        interval: 60
        repeat: true
        running: root.warm && root.grouped && !motion.running && root.cold
        onTriggered: {
            const bare = root.plan.rows.filter(row => !root.slotFor(row.entry));
            const next = bare.find(row => root.nearby(row)) ?? bare.find(row => row.shut);
            root.stoked = next?.entry ?? null;
            root.cold = !!next;
            if (next)
                root.arrange();
            root.stoked = null;
        }
    }

    property bool cold: true

    function nearby(row: var): bool {
        return Layout.inside(row, root.bodies.get(row.entry), root.viewTop - root.ahead, root.viewFloor + root.ahead);
    }

    property int moreShown: 0
    property var facesShown: []
    property var lastFront: null

    onBehindChanged: if (root.behind.length > 0)
        root.moreShown = root.behind.length
    onBehindMarksChanged: if (root.behindMarks.length > 0)
        root.facesShown = root.behindMarks

    onFrontChanged: {
        motion.running = true;
        const previous = root.lastFront;
        const recalled = root.recalled;
        root.lastFront = root.front;
        root.recalled = null;
        if (!previous || !root.front || root.fanned > 0 || root.sweeping)
            return;
        const forward = root.standing.includes(previous) && root.front !== recalled;
        if (forward) {
            root.slotFor(root.front)?.settle();
            root.slotFor(previous)?.settle();
        }
        root.advanced(forward, root.standing.length, previous);
    }

    onCardsChanged: {
        if (root.cards.length === 0) {
            root.liftedAway = [];
            rise.target = 0;
            rise.snap();
        }
        root.outgoing = root.outgoing.filter(e => root.cards.includes(e) && !e.leaving);
        if (root.sweeping && root.swept.every(e => !root.cards.includes(e)))
            root.sweeping = false;
    }

    onStandingChanged: {
        if (root.sweeping && root.standing.some(e => !root.swept.includes(e)))
            root.sweeping = false;
        if (rise.target > 0 && root.standing.some(e => !root.liftedAway.includes(e))) {
            root.liftedAway = [];
            rise.target = 0;
            rise.snap();
        }
    }

    onFannedChanged: {
        root.later();
        if (root.fanned === 0) {
            scroll.target = 0;
            scroll.snap();
        }
    }

    implicitHeight: view.height + footer.height

    Follow {
        id: clearFade

        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
        target: root.clearQuiet ? 0.3 : 1
    }

    Spring {
        id: rise

        epsilon: 0.5
    }

    Timer {
        id: clear

        interval: root.sweepStep
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            const next = root.clearing.filter(e => e && !e.leaving);
            if (next.length === 0) {
                clear.stop();
                root.clearing = [];
                return;
            }
            root.clearing = next.slice(1);
            root.flick(next[0], 1);
        }
    }

    Follow {
        id: footing

        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
        target: root.footShown ? 1 : 0
    }

    Follow {
        id: scroll

        speed: Appearance.animation.trackSpeed * 1.4
        epsilon: 0.25
    }

    Item {
        id: view

        width: root.width
        height: Math.max(0, root.naturalView - root.raised)
        clip: true
        opacity: root.liftFade

        layer.enabled: root.fades && root.fanned > 0 && (root.grouped || root.scrollMax > 0)
        layer.effect: ShaderEffect {
            id: edges

            readonly property real reach: Appearance.padding.huge
            readonly property vector4d fades: Qt.vector4d(Math.min(edges.reach, root.scrolled), Math.min(edges.reach, root.scrollMax - root.scrolled), edges.height, 1)

            fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
        }

        WheelHandler {
            enabled: root.scrollMax > 0 && root.fanned > 0.5
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

            onWheel: event => {
                const fine = event.device.type === PointerDevice.TouchPad && event.pixelDelta.y !== 0;
                const step = fine ? event.pixelDelta.y * 2 : event.angleDelta.y / 120 * root.notch;
                const from = Math.min(scroll.target, root.scrollMax);
                const to = Math.max(0, Math.min(root.scrollMax, from - step));
                event.accepted = to !== from;
                scroll.target = to;
            }
        }

        Item {
            id: sheet

            y: -(root.fanned > 0 ? root.scrolled : 0) - root.raised
            width: view.width

            Repeater {
                id: slots

                model: ScriptModel {
                    values: root.windowed
                }

                onItemAdded: (index, item) => root.slotByEntry.set(item.modelData, item)
                onItemRemoved: (index, item) => {
                    if (root.slotByEntry.get(item.modelData) === item)
                        root.slotByEntry.delete(item.modelData);
                }

                Item {
                    id: slot

                    required property var modelData

                    function fling(direction: int): void {
                        card.fling(direction);
                    }

                    function settle(): void {
                        const body = root.bodies.get(slot.modelData);
                        if (!body)
                            return;
                        body.step.value = body.step.target = slot.isFront ? 1 : 0;
                        body.step.velocity = 0;
                        root.later();
                    }

                    function take(body: var): void {
                        slot.spot = body.top;
                        slot.room = body.high;
                        slot.cardTop = body.cardTop;
                        slot.clipped = body.cut;
                        slot.open = slot.fact?.tucks ? 1 : Layout.openOf(body);
                        if (!slot.leaving)
                            slot.step = body.step.value;
                    }

                    readonly property var fact: root.plan.byEntry.get(slot.modelData) ?? null
                    readonly property bool leaving: slot.modelData?.leaving ?? false
                    readonly property Item markItem: card.markItem
                    readonly property Item cardItem: card
                    readonly property bool isFront: slot.modelData === root.front
                    readonly property var group: slot.fact?.group ?? null
                    readonly property bool spread: slot.fact?.spread ?? false
                    readonly property bool apart: slot.fact?.apart ?? false
                    readonly property int tally: slot.fact?.tally ?? 1
                    readonly property int index: slot.fact?.index ?? 0
                    readonly property var next: slot.fact?.next ?? null
                    readonly property bool loose: card.loose
                    readonly property real pull: card.pull
                    readonly property bool typical: card.collapsed || !root.briefRest

                    function near(row: var): Item {
                        root.slotted;
                        return root.slotFor(row?.entry ?? null);
                    }

                    readonly property Item above: slot.near(slot.fact?.above)
                    readonly property Item below: slot.near(slot.next)
                    readonly property bool handling: card.handling
                    readonly property bool outgoing: card.flinging
                    readonly property real cardHeight: card.implicitHeight
                    readonly property var lead: ({
                            axis: card.tileInset + card.pad + card.markSize / 2,
                            text: card.textX
                        })

                    property real spot: 0
                    property real room: 0
                    property real cardTop: 0
                    property bool clipped: false
                    property real open: 0
                    property real step: 0

                    readonly property real away: 1 - slot.step
                    readonly property bool inView: slot.y + sheet.y < view.height && slot.y + sheet.y + slot.height > 0
                    readonly property bool onScreen: slot.inView && slot.opacity > 0.005

                    onCardHeightChanged: root.later()

                    onOutgoingChanged: {
                        if (slot.outgoing && !root.outgoing.includes(slot.modelData)) {
                            root.outgoing = [...root.outgoing, slot.modelData];
                        } else if (!slot.outgoing && !slot.leaving && root.outgoing.includes(slot.modelData)) {
                            root.recalled = slot.modelData;
                            root.outgoing = root.outgoing.filter(e => e !== slot.modelData);
                            Qt.callLater(() => root.recalled = null);
                        }
                    }

                    width: sheet.width
                    height: slot.room
                    y: root.fanned > 0 ? slot.spot : slot.away * Appearance.padding.normal
                    z: root.fanned > 0 ? 0 : slot.step
                    clip: slot.clipped
                    visible: !(slot.fact?.shut ?? false)
                    scale: root.fanned > 0 ? 1 : 1 - 0.06 * slot.away
                    transformOrigin: Item.Bottom
                    opacity: !slot.inView ? 0 : root.fanned > 0 ? slot.open : slot.step * slot.step * slot.open

                    Component.onCompleted: if (root.grouped)
                        card.settle()

                    NotificationCard {
                        id: card

                        y: slot.cardTop
                        width: slot.width
                        contentLead: root.contentLead
                        entry: slot.modelData
                        readonly property bool threaded: root.threads && (slot.fact?.head ?? false) && slot.tally > 1
                        readonly property bool threadShown: card.threaded && root.openThreads.includes(slot.group.key)

                        count: slot.tally
                        countOpen: card.threaded ? card.threadShown : slot.spread
                        folded: !card.threaded && slot.tally > 1 && !slot.spread
                        collapsed: root.briefRest && slot.modelData !== root.opened && !card.threadShown
                        thread: card.threaded ? slot.group.entries.filter(e => !e.leaving).slice().reverse() : []
                        threadOpen: card.threadShown
                        passesWheel: !!root.scroller
                        expandsOnTap: root.briefRest
                        markHidden: root.hideMarks
                        cutRound: slot === root.cutSlot ? root.cutRound : -1
                        wordsHidden: root.hideMarks
                        messageReveal: root.messageReveal
                        tileless: root.tileless
                        onExpandAsked: root.expandAsked(slot.modelData)
                        onCollapseAsked: root.collapseAsked(slot.modelData)
                        tiled: root.grouped
                        joinedAbove: root.grouped && (slot.index > 0 ? !slot.apart : root.joinedTop)
                        joinedBelow: root.grouped && (slot.next ? !slot.next.apart : root.joinedBottom)
                        aboveLoose: slot.above?.loose ?? false
                        belowLoose: slot.below?.loose ?? false
                        tug: root.grouped ? ((slot.above?.pull ?? 0) + (slot.below?.pull ?? 0)) * root.tugNear + ((slot.above?.above?.pull ?? 0) + (slot.below?.below?.pull ?? 0)) * root.tugFar : 0

                        onCountTapped: card.threaded ? root.threadToggled(slot.group.key) : root.toggle(slot.group)
                        onReleased: root.part(slot.modelData, false)
                        onKept: root.part(slot.modelData, true)
                        onScrolled: by => {
                            if (!root.scroller || rise.held || !root.scroller.nudge(by))
                                root.dragBy(by);
                        }
                        onScrollEnded: speed => {
                            if (root.scroller && !rise.held)
                                root.scroller.glide(speed);
                            else
                                root.dragEnd(speed);
                        }
                    }

                    Separator {
                        x: card.side
                        width: slot.width - card.side * 2
                        visible: slot.index > 0 && root.fanned > 0.01 && !root.grouped
                        opacity: root.fanned * (1 - card.shiftFade)
                    }
                }
            }
        }
    }

    Item {
        id: footer

        y: view.height
        width: root.width
        height: Math.max(0, root.footerHeight * footing.value - Math.max(0, root.raised - root.naturalView))
        clip: true
        opacity: footing.value * root.liftFade
        visible: footing.value > 0.01

        Row {
            id: faces

            x: Appearance.padding.card
            y: (root.footerHeight - Appearance.padding.card - height) / 2
            spacing: Appearance.padding.hair
            opacity: 1 - root.fanned
            visible: opacity > 0.01

            Repeater {
                model: root.facesShown.filter(e => e)

                NotificationMark {
                    required property var modelData

                    entry: modelData
                    size: Appearance.font.line.small
                }
            }
        }

        StyledText {
            anchors.left: faces.right
            anchors.leftMargin: Appearance.padding.small
            anchors.verticalCenter: faces.verticalCenter
            text: `${root.moreShown} more`
            color: Appearance.colour.textFaint
            opacity: 1 - root.fanned
            visible: opacity > 0.01
        }

        Button {
            id: historyButton

            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.card
            y: (root.footerHeight - Appearance.padding.card - height) / 2
            size: 0
            style: "ring"
            icon: "notifications"
            text: "all notifications"
            opacity: root.fanned
            visible: opacity > 0.01 && !root.grouped
            onClicked: root.history()
        }

        Button {
            id: clearButton

            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.card
            y: (root.footerHeight - Appearance.padding.card - height) / 2
            size: 0
            style: "ring"
            icon: "clear_all"
            text: "clear all"
            enabled: !root.clearQuiet
            opacity: clearFade.value
            onClicked: root.clearAll(null)
        }
    }
}
