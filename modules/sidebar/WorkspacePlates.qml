pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import "workspaces.js" as Workspaces

Item {
    id: root

    required property string screen

    readonly property string iconMode: Config.values.sidebar.workspaces.iconMode

    readonly property int slot: Appearance.sizes.workspaceSlot
    readonly property int iconSize: Appearance.sizes.workspaceIcon
    readonly property int pitch: Appearance.sizes.workspaceWindowPitch

    readonly property real lane: Math.round((root.width - root.slot) / 2)

    readonly property int dot: Math.round(root.slot * Appearance.sizes.workspaceEmptyReach)

    readonly property real radius: Appearance.rounding.normal

    readonly property int bleedUp: Math.floor(Appearance.sizes.workspaceGap / 2)
    readonly property int bleedDown: Appearance.sizes.workspaceGap - root.bleedUp

    readonly property int barH: Appearance.font.iconSize
    readonly property int barGap: Appearance.padding.hair
    readonly property int rackGap: Appearance.padding.large

    readonly property int barMark: Math.round(root.barH * 0.7)

    readonly property real overhang: Appearance.padding.hair

    property int hovered: -1
    property int racked: -1

    readonly property var deck: Hypr.specialDeck

    readonly property int barStep: root.barMark + root.barGap

    readonly property real rackTop: layout.total + root.rackGap
    readonly property real rackHeight: root.deck.reduce((sum, entry, i) => sum + root.barHeight(entry) + (i ? root.barGap : 0), 0)

    function barY(i: int): real {
        let y = root.rackTop;
        for (let k = 0; k < i; k++)
            y += root.barHeight(root.deck[k]) + root.barGap;
        return y;
    }

    function barClasses(entry: var): var {
        const out = [];
        for (const w of entry.windows) {
            const cls = Hypr.classOf(w);
            if (out.indexOf(cls) < 0)
                out.push(cls);
        }
        return out;
    }

    function barHeight(entry: var): real {
        return root.barH + Math.max(0, root.barClasses(entry).length - 1) * root.barStep;
    }

    function barRowY(row: int, size: real): real {
        return Math.round(root.barH / 2 + row * root.barStep - size / 2);
    }

    function barName(entry: var): string {
        const classes = root.barClasses(entry);
        if (classes.length === 1)
            return Apps.nameFor(classes[0]);
        const label = entry.label ?? "";
        return label ? label.charAt(0).toUpperCase() + label.slice(1) : "";
    }

    function barWidth(entry: var): real {
        return entry.windows.length ? Math.max(Math.round(root.slot * Appearance.sizes.workspaceBusyReach), root.barMark + root.barGap * 2) : root.dot;
    }

    implicitHeight: layout.total + (root.deck.length ? root.rackGap + root.rackHeight : 0)

    WorkspaceModel {
        id: layout

        screen: root.screen
        base: root.slot
        pitch: root.pitch

        stack: true
    }

    readonly property int activeIndex: layout.active - layout.band
    readonly property bool onColumn: root.activeIndex >= 0 && root.activeIndex < layout.slots.length

    property int held: 0

    readonly property var heldGeom: layout.slots[root.held] ?? ({
            y: 0,
            h: root.slot
        })

    onActiveIndexChanged: {
        if (!root.onColumn)
            return;

        const cold = markShown.value < 0.01;
        root.held = root.activeIndex;
        if (cold) {
            markY.snap();
            markH.snap();
        }
    }

    property int heldSlot: 0
    property int heldBar: -1

    readonly property bool hovering: root.hovered >= 0 || root.racked >= 0

    readonly property var hoverGeom: {
        if (root.heldBar >= 0) {
            const e = root.deck[root.heldBar];
            return {
                y: root.barY(root.heldBar),
                h: e ? root.barHeight(e) : root.barH,
                w: e ? root.barWidth(e) : root.dot
            };
        }
        const s = layout.slots[root.heldSlot] ?? ({
                y: 0,
                h: root.slot
            });

        const solid = root.slotSolid(s);
        const h = solid ? s.h : root.dot;
        return {
            y: s.y + (s.h - h) / 2,
            h,
            w: solid ? root.slot : root.dot
        };
    }

    function slotSolid(s: var): bool {
        return !!s && ((s.windows?.length ?? 0) > 0 || layout.active === s.id);
    }

    onHoveredChanged: if (root.hovered >= 0)
        root.mark(root.hovered, -1)

    onRackedChanged: if (root.racked >= 0)
        root.mark(-1, root.racked)

    function mark(slotIndex: int, barIndex: int): void {
        const cold = lit.value < 0.01;
        root.heldSlot = slotIndex;
        root.heldBar = barIndex;
        if (cold) {
            hoverY.snap();
            hoverH.snap();
            hoverW.snap();
        }
    }

    readonly property var tags: {
        if (root.heldBar >= 0)
            return [];
        const s = layout.slots[root.heldSlot];
        if (!s)
            return [];
        return s.marks.filter(m => m.count > 1).map(m => ({
                    row: m.row,
                    count: m.count
                }));
    }

    TextMetrics {
        id: digit

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        text: "0"
    }

    readonly property real tagAir: Appearance.padding.hair

    function tagWidth(count: int): real {
        const digits = `${count}`.length;
        return Math.round((digits - 1) * digit.advanceWidth + digit.tightBoundingRect.width) + root.tagAir * 2;
    }

    readonly property real tagHeight: Math.round(digit.tightBoundingRect.height) + root.tagAir * 2

    readonly property real tagX: root.lane + (root.slot + root.iconSize) / 2 + root.tagAir

    readonly property real tagBed: Appearance.padding.small

    function tagY(row: int, h: real): real {
        return hoverY.value + (root.slot - root.pitch) / 2 + row * root.pitch + (root.pitch - h) / 2;
    }

    readonly property var blobs: root.grown.value < 0.01 ? [] : root.tags.map(t => {
        const w = root.tagWidth(t.count) * root.grown.value + root.tagBed * 2;
        const h = root.tagHeight * root.grown.value + root.tagBed * 2;
        return {
            x: root.tagX + (root.tagWidth(t.count) - w) / 2 + root.tagBed,
            y: root.tagY(t.row, h - root.tagBed * 2) - root.tagBed,
            w,
            h,
            radius: Math.min(Appearance.rounding.normal, h / 2),
            smooth: Appearance.sizes.melt / 3
        };
    })

    readonly property Follow grown: growth

    Follow {
        id: growth

        speed: Appearance.animation.revealSpeed
        target: root.tags.length && root.hovering && !layout.scrubbing ? 1 : 0
        epsilon: 0.005
    }

    Travel {
        id: markY

        target: root.heldGeom.y
    }

    Travel {
        id: markH

        target: root.heldGeom.h
    }

    Follow {
        id: markShown

        speed: Appearance.animation.revealSpeed
        target: root.onColumn ? 1 : 0
        epsilon: 0.005
    }

    Follow {
        id: hoverY

        speed: Appearance.animation.trackSpeed
        target: root.hoverGeom.y
    }

    Follow {
        id: hoverH

        speed: Appearance.animation.trackSpeed
        target: root.hoverGeom.h
    }

    Follow {
        id: hoverW

        speed: Appearance.animation.trackSpeed
        target: root.hoverGeom.w
    }

    Follow {
        id: lit

        speed: Appearance.animation.revealSpeed

        target: root.hovering && !layout.scrubbing ? 1 : 0
        epsilon: 0.005
    }

    Component.onCompleted: {
        root.held = root.onColumn ? root.activeIndex : 0;
        root.heldSlot = root.held;
        markY.snap();
        markH.snap();
        markShown.snap();
        hoverY.snap();
        hoverH.snap();
        hoverW.snap();
    }

    MouseArea {
        id: backstop

        Accessible.ignored: true

        x: 0
        y: 0
        width: root.width
        height: layout.total

        preventStealing: layout.scrubbing

        onPressed: mouse => {
            const p = backstop.mapToItem(null, mouse.x, mouse.y);
            layout.scrubPress(p.x, p.y);
        }

        onPositionChanged: mouse => {
            if (!backstop.pressed)
                return;
            const p = backstop.mapToItem(null, mouse.x, mouse.y);
            layout.scrubMove(p.x, p.y);
        }

        onReleased: layout.scrubRelease()
        onCanceled: layout.scrubCancel()

        onWheel: wheel => layout.scrubWheel(wheel)
    }

    SquircleRect {
        x: root.lane
        y: markY.value
        width: root.slot
        height: markH.value
        radius: root.radius
        color: Appearance.colour.fillStrong
        opacity: markShown.value

        SquircleRect {
            anchors.fill: parent
            radius: root.radius
            color: Appearance.colour.chosen
            rim: 1
            opacity: eclipseFade.value

            Follow {
                id: eclipseFade

                target: layout.eclipsed ? 0 : 1
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }
    }

    SquircleRect {
        x: Math.round((root.width - width) / 2)
        y: hoverY.value
        width: hoverW.value
        height: hoverH.value
        radius: root.radius
        color: Appearance.colour.fillStrong
        opacity: lit.value
    }

    Repeater {

        model: root.deck.length

        delegate: ScratchpadEntry {
            id: bar

            deck: root.deck
            openSpecial: layout.special

            readonly property string name: root.barName(bar.entry)
            readonly property var classes: root.barClasses(bar.entry)

            Accessible.role: Accessible.Button
            Accessible.name: bar.name || "Scratchpad"
            Accessible.checkable: true
            Accessible.checked: bar.open
            Accessible.onPressAction: if (bar.enabled)
                Hypr.toggleSpecial(bar.entry.name)

            x: Math.round((root.width - width) / 2)
            y: root.barY(bar.index)
            width: root.barWidth(bar.entry)
            height: root.barHeight(bar.entry)

            SquircleRect {
                anchors.centerIn: parent
                width: plateWidth.value
                height: plateHeight.value
                radius: root.radius
                color: Appearance.colour.fill

                Follow {
                    id: plateWidth

                    target: bar.open ? root.dot : bar.width
                    speed: Appearance.animation.trackSpeed
                    startsAtTarget: true
                }

                Follow {
                    id: plateHeight

                    target: bar.open ? root.dot : bar.height
                    speed: Appearance.animation.trackSpeed
                    startsAtTarget: true
                }

                SquircleRect {
                    anchors.fill: parent
                    radius: root.radius
                    color: Appearance.colour.chosen
                    opacity: openFade.value
                }
            }

            Follow {
                id: openFade

                target: bar.open ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Item {
                anchors.fill: parent
                opacity: 1 - openFade.value

                Repeater {
                    model: ScriptModel {
                        values: bar.classes
                    }

                    delegate: AppMark {
                        id: classMark

                        required property string modelData
                        required property int index

                        x: Math.round((bar.width - root.barMark) / 2)
                        y: root.barRowY(classMark.index, root.barMark)
                        size: root.barMark
                        spec: AppIcons.markFor(classMark.modelData, root.iconMode)
                        fits: AppIcons.fits
                        onMeasured: (path, box) => AppIcons.recordFit(path, box)
                        fallback: Apps.iconFor(classMark.modelData)
                        color: Appearance.colour.textDim
                    }
                }
            }

            MouseArea {
                id: barMouse

                x: -bar.x
                y: -root.barGap
                width: root.width
                height: parent.height + root.barGap * 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.racked = bar.index
                onExited: if (root.racked === bar.index)
                    root.racked = -1
                onClicked: Hypr.toggleSpecial(bar.entry.name)

                property bool naming: false

                pressAndHoldInterval: Appearance.animation.longPress

                onPressAndHold: {
                    barMouse.naming = true;
                    Tooltips.request(bar, bar.name, true);
                }

                onReleased: if (barMouse.naming) {
                    barMouse.naming = false;
                    Tooltips.release(bar);
                }

                onCanceled: if (barMouse.naming) {
                    barMouse.naming = false;
                    Tooltips.release(bar);
                }

                HoverTip {
                    text: bar.name
                    host: bar

                    now: true
                }
            }
        }
    }

    Repeater {

        model: Math.max(layout.count, layout.live.length)

        delegate: Item {
            id: slotItem

            required property int index
            readonly property var info: layout.slots[index] ?? ({
                    id: layout.idAt(index),
                    windows: [],
                    marks: []
                })
            readonly property var geom: layout.at(index)

            readonly property bool isActive: layout.active === slotItem.info.id

            readonly property bool covered: slotItem.isActive && layout.eclipsed

            Accessible.role: Accessible.PageTab
            Accessible.name: `Workspace ${slotItem.info.id}`
            Accessible.selectable: true
            Accessible.selected: slotItem.isActive
            Accessible.ignored: slotItem.index >= layout.count
            Accessible.onPressAction: if (slotItem.enabled)
                slotItem.press(null)

            function press(mark: var): void {
                if (mark && !slotItem.isActive)
                    Hypr.switchTo(slotItem.info.id);
                if (mark)
                    Hypr.focusClient(slotItem.info.windows.find(w => Hypr.classOf(w) === mark.cls && Hypr.isFocused(w)) ?? mark.client);
                else
                    Hypr.switchTo(slotItem.info.id);
            }

            function markUnder(point: point): var {
                const x = point.x - (cell.width - root.slot) / 2;
                if (slotItem.covered || x < 0 || x > root.slot)
                    return null;
                const rows = slotItem.info.marks.length;
                const row = Workspaces.markRow(point.y, root.slot, root.pitch, rows);
                return slotItem.info.marks.find(m => (m.row ?? 0) === row) ?? null;
            }

            y: slotItem.geom.y
            width: root.width
            height: slotItem.geom.h

            MouseArea {
                id: slotMouse

                anchors.fill: parent
                anchors.topMargin: -root.bleedUp
                anchors.bottomMargin: -root.bleedDown
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                preventStealing: layout.scrubbing
                onEntered: root.hovered = slotItem.index
                onExited: if (root.hovered === slotItem.index)
                    root.hovered = -1

                onPressed: mouse => {
                    const p = slotMouse.mapToItem(null, mouse.x, mouse.y);
                    layout.scrubPress(p.x, p.y);
                }

                onPositionChanged: mouse => {

                    if (!slotMouse.pressed)
                        return;
                    const p = slotMouse.mapToItem(null, mouse.x, mouse.y);
                    layout.scrubMove(p.x, p.y);
                }

                onReleased: mouse => {
                    if (layout.scrubRelease())
                        return;
                    slotItem.press(slotItem.markUnder(slotMouse.mapToItem(cell, mouse.x, mouse.y)));
                }

                onCanceled: layout.scrubCancel()

                onWheel: wheel => layout.scrubWheel(wheel)

                Component.onDestruction: {
                    if (slotMouse.pressed)
                        layout?.scrubCancel();
                }
            }

            SquircleRect {
                id: cell

                readonly property bool solid: root.slotSolid(slotItem.info)

                readonly property real fullTarget: cell.solid ? 1 : 0

                readonly property real full: fullness.value

                width: Math.round(root.dot + (root.slot - root.dot) * cell.full)
                height: Math.round(root.dot + (parent.height - root.dot) * cell.full)
                x: Math.round((parent.width - width) / 2)
                y: Math.round((parent.height - height) / 2)

                radius: root.radius

                color: Appearance.colour.fill

                Follow {
                    id: fullness

                    target: cell.fullTarget
                    speed: Appearance.animation.trackSpeed
                    epsilon: Appearance.animation.fadeEpsilon
                    startsAtTarget: true
                }

                Repeater {

                    model: ScriptModel {
                        values: slotItem.info.marks
                    }

                    delegate: Item {
                        id: row

                        required property var modelData
                        required property int index

                        readonly property string appClass: row.modelData.cls ?? ""
                        readonly property int count: row.modelData.count ?? 1

                        readonly property bool lit: row.count > 1 ? slotItem.info.windows.some(w => Hypr.classOf(w) === row.appClass && Hypr.isFocused(w)) : Hypr.isFocused(row.modelData.client)

                        x: Math.round((cell.width - root.slot) / 2)
                        y: (root.slot - root.pitch) / 2 + (row.modelData.row ?? row.index) * root.pitch
                        width: root.slot
                        height: root.pitch
                        opacity: coverFade.value

                        readonly property string title: row.count > 1 ? `${Apps.nameFor(row.appClass)} (${row.count})` : (row.modelData.client?.title || row.modelData.client?.lastIpcObject?.title || Apps.nameFor(row.appClass))

                        Accessible.role: Accessible.Button
                        Accessible.name: row.title
                        Accessible.selected: row.lit
                        Accessible.onPressAction: if (row.enabled)
                            slotItem.press(slotItem.covered ? null : row.modelData)

                        HoverTip {
                            text: slotItem.covered ? "" : row.title
                            host: row
                        }

                        Follow {
                            id: coverFade

                            target: slotItem.covered ? 0 : 1
                            speed: Appearance.animation.trackSpeed
                            epsilon: Appearance.animation.fadeEpsilon
                            startsAtTarget: true
                        }

                        AppMark {
                            anchors.centerIn: parent
                            size: root.iconSize
                            spec: AppIcons.markFor(row.appClass, root.iconMode)
                            fits: AppIcons.fits
                            onMeasured: (path, box) => AppIcons.recordFit(path, box)
                            fallback: Apps.iconFor(row.appClass)

                            color: markTone.value

                            FollowColour {
                                id: markTone

                                target: slotItem.isActive && !layout.eclipsed ? Appearance.colour.onChosen : row.lit ? Appearance.colour.text : Appearance.colour.textDim
                                speed: Appearance.animation.revealSpeed
                            }
                        }

                    }
                }
            }
        }
    }

    Repeater {
        model: root.tags

        delegate: SquircleRect {
            id: tag

            required property var modelData

            readonly property real fullW: root.tagWidth(tag.modelData.count)

            readonly property bool onActive: layout.active === layout.idAt(root.heldSlot) && !layout.eclipsed

            width: tag.fullW * growth.value
            height: root.tagHeight * growth.value
            x: root.tagX + (tag.fullW - width) / 2
            y: root.tagY(tag.modelData.row, height)
            visible: growth.value > 0.01

            radius: root.radius
            color: Appearance.colour.fill

            SquircleRect {
                anchors.fill: parent
                radius: root.radius
                color: Appearance.colour.fillStrong
            }

            SquircleRect {
                anchors.fill: parent
                radius: root.radius
                color: Appearance.colour.chosen
                visible: tag.onActive
            }

            InkText {
                anchors.centerIn: parent

                anchors.horizontalCenterOffset: inkOffsetX
                anchors.verticalCenterOffset: inkOffsetY

                opacity: Math.max(0, (growth.value - 0.4) / 0.6)

                text: `${tag.modelData.count}`
                Accessible.ignored: true
                color: tag.onActive ? Appearance.colour.onChosen : Appearance.colour.text
            }
        }
    }

    Repeater {
        model: root.deck.length

        delegate: ScratchpadEntry {
            id: pad

            deck: root.deck
            openSpecial: layout.special

            readonly property var windows: pad.entry.windows
            readonly property int rows: Math.max(1, pad.windows.length)

            readonly property real full: root.slot + (pad.rows - 1) * root.pitch
            readonly property real cardW: root.slot - root.overhang * 2
            readonly property real cardY: markY.value + (markH.value - pad.full) / 2
            readonly property real barW: root.barWidth(pad.entry)
            readonly property var classes: root.barClasses(pad.entry)

            readonly property real shown: reveal.value

            Accessible.ignored: true

            function reach(from: real, to: real): real {
                return from + (to - from) * pad.shown;
            }

            x: Math.round((root.width - width) / 2)
            width: pad.reach(pad.barW, pad.cardW)
            height: pad.reach(root.barHeight(pad.entry), pad.full)
            y: pad.reach(root.barY(pad.index), pad.cardY)
            visible: pad.shown > 0

            Follow {
                id: reveal

                target: pad.open ? 1 : 0
                speed: Appearance.animation.trackSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hypr.toggleSpecial(pad.entry.name)

                onWheel: wheel => wheel.accepted = true
            }

            GlassPanel {
                id: card

                anchors.fill: parent

                opacity: Math.min(1, pad.shown * 2)

                radius: root.radius

                SquircleRect {
                    anchors.fill: parent
                    radius: root.radius
                    color: Appearance.colour.fillStronger
                }

                Repeater {
                    model: ScriptModel {
                        values: pad.windows
                    }

                    delegate: AppMark {
                        id: mark

                        required property var modelData
                        required property int index

                        readonly property real markSize: pad.reach(root.barMark, root.iconSize)
                        readonly property int barRow: Math.max(0, pad.classes.indexOf(Hypr.classOf(mark.modelData)))

                        x: Math.round((pad.width - mark.markSize) / 2)
                        y: pad.reach(root.barRowY(mark.barRow, mark.markSize), root.slot / 2 + mark.index * root.pitch - mark.markSize / 2)
                        size: Math.round(mark.markSize)

                        spec: AppIcons.markFor(Hypr.classOf(mark.modelData), root.iconMode)
                        fits: AppIcons.fits
                        onMeasured: (path, box) => AppIcons.recordFit(path, box)
                        fallback: Apps.iconFor(Hypr.classOf(mark.modelData))
                        color: Hypr.isFocused(mark.modelData) ? Appearance.colour.text : Appearance.colour.textDim
                    }
                }
            }
        }
    }
}
