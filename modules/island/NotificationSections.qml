pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.notifications
import qs.services
import "notification-sections.js" as Sections

Item {
    id: root

    property var groups: []
    property var holders: []
    property bool watched: false
    property bool built: true
    property bool kept: false
    property real maxHeight: 100000
    property real contentLead: Appearance.padding.card

    property bool alsoClearable: false

    signal chosen(var activity)
    signal lifted
    signal clearing

    readonly property var sections: Sections.split(root.groups, root.holders.length)
    property var picked: null
    readonly property var opened: root.picked === "none" ? null : root.picked && !root.picked.leaving ? root.picked : Sections.newest(root.groups)

    function drawn(): var {
        return root.placed.filter(p => p.entry && p.top - scroller.contentY < root.viewHeight && p.top + p.height - scroller.contentY > 0).map(p => p.entry);
    }

    readonly property real markSize: Appearance.font.line.small + Appearance.padding.small
    readonly property real barHeight: root.markSize + Appearance.padding.small * 2
    readonly property real barRoom: root.barHeight + Appearance.padding.small
    readonly property real fullHeight: list.implicitHeight
    readonly property bool clearable: root.alsoClearable || root.groups.some(g => (g.entries ?? []).some(e => !e.leaving))
    readonly property real footHeight: Math.max(root.barHeight, clearButton.implicitHeight)
    readonly property real clearRoom: (root.footHeight + Appearance.padding.small) * clearShown.value
    readonly property bool overflows: root.fullHeight + root.clearRoom > root.maxHeight + 0.5
    readonly property real footRoom: Math.max(root.clearRoom, root.overflows ? root.barRoom : 0)
    readonly property real viewHeight: root.overflows ? Math.max(0, root.maxHeight - root.footRoom) : root.fullHeight
    readonly property bool handling: {
        for (let i = 0; i < sectionRepeater.count; i++) {
            const section = sectionRepeater.itemAt(i);
            if (section && (section.deck.handling || section.relayDeck.handling || section.freshDeck.handling))
                return true;
        }
        return false;
    }

    implicitHeight: root.overflows ? root.maxHeight : root.fullHeight + root.clearRoom

    function clearAll(): void {
        root.clearing();
        for (let i = 0; i < sectionRepeater.count; i++) {
            const section = sectionRepeater.itemAt(i);
            if (!section)
                continue;
            section.freshDeck.clearAll(null);
            if (root.relayOpen)
                section.relayDeck.clearAll(null);
            else
                for (const group of section.modelData.relayed)
                    for (const entry of group.entries ?? [])
                        Notifications.forget(entry);
            section.deck.clearAll(null);
        }
    }

    function foldAll(): void {
        for (let i = 0; i < sectionRepeater.count; i++) {
            sectionRepeater.itemAt(i)?.deck.foldAll();
            sectionRepeater.itemAt(i)?.relayDeck.foldAll();
            sectionRepeater.itemAt(i)?.freshDeck.foldAll();
        }
    }

    property bool relayOpen: false
    property var openThreads: []

    onBuiltChanged: if (root.built)
        root.kept = true

    onWatchedChanged: {
        if (root.watched) {
            settle.stop();
            root.glimpse();
            return;
        }
        wheel.scrollTo(0);
        root.relayOpen = false;
        root.picked = null;
        settle.restart();
    }

    onGroupsChanged: if (root.watched)
        root.glimpse()

    function glimpse(): void {
        for (const group of root.groups)
            for (const entry of group.entries ?? [])
                if (entry.fresh)
                    entry.glimpsed = true;
    }

    Timer {
        id: settle

        interval: 20000
        onTriggered: {
            for (const group of root.groups)
                for (const entry of group.entries ?? [])
                    if (entry.fresh && entry.glimpsed)
                        entry.fresh = false;
        }
    }

    property var placed: []

    readonly property var placeKey: [list.implicitHeight, sectionRepeater.count, root.relayOpen, root.watched]

    onPlaceKeyChanged: root.remeasure()

    function remeasure(): void {
        if (!root.watched)
            return;
        Qt.callLater(root.locate);
        quiet.restart();
    }

    function locate(): void {
        root.placed = root.measurePlaced();
    }

    Timer {
        id: quiet

        interval: 150
        onTriggered: root.locate()
    }

    Component.onCompleted: quiet.restart()

    function measurePlaced(): var {
        const out = [];
        for (let i = 0; i < sectionRepeater.count; i++) {
            const section = sectionRepeater.itemAt(i);
            if (!section)
                continue;
            const rowCount = section.rows.count;
            for (let h = 0; h < rowCount; h++) {
                const row = section.rows.itemAt(h);
                if (row)
                    out.push({
                        key: `holder:${row.modelData.key}`,
                        holder: row.modelData,
                        item: row,
                        top: section.y + section.rowsTop + row.y,
                        height: row.height
                    });
            }
            if (section.modelData.fresh.length > 0)
                section.freshDeck.placed.forEach((p, n) => out.push({
                        key: `entry:${p.entry.id || `fresh:${n}`}`,
                        entry: p.entry,
                        item: p.item,
                        top: section.y + section.freshDeck.y + p.top,
                        height: p.height
                    }));
            if (section.modelData.relayed.length > 0 && section.digest.newest)
                out.push({
                    key: "relay",
                    entry: section.digest.newest,
                    item: section.digest,
                    top: section.y + section.relayBlock.y + section.digest.y,
                    height: section.digest.height
                });
            for (const deck of [section.relayDeck, section.deck])
                if (deck === section.relayDeck ? root.relayOpen && section.modelData.relayed.length > 0 : section.modelData.groups.length > 0)
                    deck.placed.forEach((p, n) => out.push({
                            key: `entry:${p.entry.id || `${section.modelData.key}:${n}`}`,
                            entry: p.entry,
                            item: p.item,
                            top: section.y + (deck === section.relayDeck ? section.relayBlock.y + deck.parent.y : 0) + deck.y + p.top,
                            height: p.height
                        }));
        }
        return out;
    }

    readonly property int chipMax: Math.ceil(root.width / Math.max(1, root.markSize + Appearance.padding.small)) + 1
    readonly property var below: {
        const out = [];
        if (!root.overflows)
            return out;
        for (const p of root.placed) {
            const shown = 1 - Sections.seen(p.top - scroller.contentY, p.height, 0, root.viewHeight);
            if (shown > 0.001)
                out.push({
                    key: p.key,
                    entry: p.entry,
                    holder: p.holder,
                    shown: shown
                });
            if (out.length >= root.chipMax)
                break;
        }
        return out;
    }

    Flickable {
        id: scroller

        function nudge(by: real): bool {
            const to = wheel.bound(scroller.contentY - by);
            if (Math.abs(to - scroller.contentY) < 0.01)
                return false;
            wheel.stop();
            scroller.contentY = to;
            return true;
        }

        function glide(speed: real): void {
            wheel.scrollTo(scroller.contentY - speed * 260);
        }

        readonly property var footCut: {
            if (!root.overflows || !root.watched)
                return null;
            const bottom = scroller.contentY + root.viewHeight;
            const cut = root.placed.find(p => p.item && p.height > 0.5 && p.top < bottom && p.top + p.height > bottom);
            if (!cut)
                return null;
            let groupTop = cut.top;
            for (let i = 0; i < sectionRepeater.count; i++) {
                const section = sectionRepeater.itemAt(i);
                if (section && section.y < bottom && section.y + section.height > bottom)
                    groupTop = section.y;
            }
            return {
                item: cut.item,
                radius: Math.max(0, Math.min(Appearance.rounding.normal, (bottom - groupTop) / 2))
            };
        }
        readonly property real headCorner: {
            if (!root.overflows || !root.watched || scroller.contentY < 0.5)
                return 0;
            list.implicitHeight;
            const edge = scroller.contentY;
            for (let i = 0; i < sectionRepeater.count; i++) {
                const section = sectionRepeater.itemAt(i);
                if (section && section.y < edge && section.y + section.height > edge)
                    return Math.max(0, Math.min(Appearance.rounding.normal, (section.y + section.height - edge) / 2));
            }
            return 0;
        }
        readonly property Item cutItem: scroller.footCut?.item ?? null
        readonly property real footCorner: scroller.footCut?.radius ?? 0

        width: root.width
        height: root.viewHeight
        contentHeight: list.implicitHeight
        interactive: root.overflows
        boundsBehavior: Flickable.StopAtBounds
        clip: root.overflows

        layer.enabled: scroller.footCorner > 0.5 || scroller.headCorner > 0.5
        layer.effect: ShaderEffect {
            property vector4d box: Qt.vector4d(Appearance.padding.small, scroller.width - Appearance.padding.small, scroller.width, scroller.height)
            property real corner: scroller.footCorner
            property real power: 2 + (Appearance.rounding.power - 2) * Math.min(1, scroller.footCorner / Appearance.rounding.normal)
            property real head: scroller.headCorner
            property real headPower: 2 + (Appearance.rounding.power - 2) * Math.min(1, scroller.headCorner / Appearance.rounding.normal)

            fragmentShader: Qt.resolvedUrl("../../components/roundedends.frag.qsb")
        }

        WheelStep {
            id: wheel

            flick: scroller
        }

        Column {
            id: list

            width: scroller.width
            spacing: Appearance.padding.normal

            Repeater {
                id: sectionRepeater

                model: ScriptModel {
                    values: root.built || root.kept || root.handling ? root.sections : []
                    objectProp: "key"
                }

                Column {
                    id: section

                    required property var modelData

                    readonly property alias deck: deck
                    readonly property alias relayDeck: relayDeck
                    readonly property alias digest: digest
                    readonly property alias relayHolder: relayHolder
                    readonly property alias relayBlock: relayBlock
                    readonly property alias freshDeck: freshDeck
                    readonly property alias rows: holderRows
                    readonly property real rowsTop: holderColumn.y

                    width: list.width
                    spacing: Appearance.stroke.line

                    onYChanged: root.remeasure()

                    PictureOffer {
                        width: parent.width
                        visible: section.modelData.key === "messages" && ChatNetworks.offer
                        contentLead: root.contentLead
                    }

                    AlertDeck {
                        id: freshDeck

                        cutSlot: scroller.cutItem
                        cutRound: scroller.footCorner

                        onPlacedChanged: root.remeasure()

                        joinedBottom: relayBlock.visible || holderColumn.visible || deck.visible
                        width: parent.width
                        visible: section.modelData.fresh.length > 0
                        groups: section.modelData.fresh
                        fanned: 1
                        footed: false
                        fades: false
                        contentLead: root.contentLead
                        liftsAway: false
                        unseen: !root.watched
                        briefRest: true
                        opened: root.opened
                        scroller: scroller
                        viewFrom: scroller.contentY - section.y - freshDeck.y
                        viewSpan: root.maxHeight

                        onDismissed: entry => Notifications.forget(entry)
                        onKept: entry => Notifications.forget(entry)
                        onLifted: root.lifted()
                        onExpandAsked: entry => root.picked = entry
                        onCollapseAsked: entry => root.picked = "none"
                        threads: true
                        openThreads: root.openThreads
                        onThreadToggled: key => root.openThreads = root.openThreads.includes(key) ? root.openThreads.filter(k => k !== key) : [...root.openThreads, key]
                    }

                    Item {
                        id: relayBlock

                        width: parent.width
                        height: digest.height + relayHolder.height
                        visible: section.modelData.relayed.length > 0

                        SquircleRect {
                            readonly property real upperCorner: freshDeck.visible ? 0 : scroller.cutItem === digest ? scroller.footCorner : Appearance.rounding.normal
                            readonly property real lowerCorner: holderColumn.visible || deck.visible ? 0 : Appearance.rounding.normal

                            x: Appearance.padding.small
                            width: parent.width - x * 2
                            height: parent.height
                            topLeftRadius: upperCorner
                            topRightRadius: upperCorner
                            bottomLeftRadius: lowerCorner
                            bottomRightRadius: lowerCorner
                            cornerPower: scroller.cutItem === digest ? 2 + (Appearance.rounding.power - 2) * Math.min(1, scroller.footCorner / Appearance.rounding.normal) : Appearance.rounding.power
                            color: Appearance.colour.tile
                        }

                        Column {
                            width: parent.width

                            RelayDigest {
                                id: digest

                                width: parent.width
                                visible: section.modelData.relayed.length > 0
                                chats: section.modelData.relayed
                                open: root.relayOpen
                                contentLead: root.contentLead
                                onToggled: root.relayOpen = !root.relayOpen
                            }

                            Item {
                                id: relayHolder

                                readonly property real reveal: digest.opening

                                width: parent.width
                                height: relayDeck.implicitHeight * Math.max(0, relayHolder.reveal)
                                visible: (digest.moving || root.relayOpen) && section.modelData.relayed.length > 0
                                clip: digest.moving

                                AlertDeck {
                                    id: relayDeck

                                    cutSlot: scroller.cutItem
                                    cutRound: scroller.footCorner

                                    onPlacedChanged: root.remeasure()

                                        width: parent.width
                                    opacity: Math.max(0, Math.min(1, (relayHolder.reveal - 0.4) / 0.6))
                                    groups: section.modelData.relayed
                                    fanned: 1
                                    footed: false
                                    fades: false
                                    contentLead: root.contentLead
                                    liftsAway: false
                                                unseen: !root.watched
                                    briefRest: true
                                    opened: root.opened
                                    scroller: scroller
                                    viewFrom: scroller.contentY - section.y - relayBlock.y - digest.height
                                    viewSpan: root.maxHeight
                                    hideMarks: digest.moving || !root.relayOpen
                                    pinned: digest.moving ? digest.flying : []
                                tileless: true
                                threads: true
                                messageReveal: Math.max(0, Math.min(1, (digest.opening - 0.55) / 0.45))
                                openThreads: root.openThreads
                                onThreadToggled: key => root.openThreads = root.openThreads.includes(key) ? root.openThreads.filter(k => k !== key) : [...root.openThreads, key]

                                    onDismissed: entry => Notifications.forget(entry)
                                    onKept: entry => Notifications.forget(entry)
                                    onLifted: root.lifted()
                                    onExpandAsked: entry => root.picked = entry
                        onCollapseAsked: entry => root.picked = "none"
                                }
                            }
                        }

                        Item {
                            id: flyers

                            readonly property real t: digest.opening

                            anchors.fill: parent
                            z: 2
                            visible: digest.moving

                            Repeater {
                                model: digest.flying

                                Item {
                                    id: flight

                                    required property var modelData

                                    readonly property real t: flyers.t
                                    readonly property Item line: digest.lineFor(flight.modelData)
                                    readonly property Item card: {
                                        relayDeck.slotted;
                                        return relayDeck.slotFor(flight.modelData)?.cardItem ?? null;
                                    }

                                    function from(item: Item): point {
                                        if (!item)
                                            return Qt.point(0, 0);
                                        const at = item.mapToItem(digest, 0, 0);
                                        return Qt.point(at.x, at.y + Appearance.padding.normal * digest.opening);
                                    }

                                    function to(item: Item, fallback: point): point {
                                        if (!item)
                                            return fallback;
                                        const at = item.mapToItem(relayDeck, 0, 0);
                                        return Qt.point(at.x, digest.openHeight + at.y);
                                    }

                                    anchors.fill: parent
                                    visible: !!flight.line

                                    NotificationMark {
                                        id: flyer

                                        readonly property Item fromItem: flight.line?.faceItem ?? null
                                        readonly property Item toItem: flight.card?.markItem ?? null
                                        readonly property real fromSize: flyer.fromItem?.width ?? 0
                                        readonly property real toSize: flyer.toItem?.width ?? flyer.fromSize
                                        readonly property point start: {
                                            flight.t;
                                            return flight.from(flyer.fromItem);
                                        }
                                        readonly property point end: {
                                            flight.t;
                                            return flight.to(flyer.toItem, flyer.start);
                                        }
                                        readonly property real cx: flyer.start.x + flyer.fromSize / 2 + (flyer.end.x + flyer.toSize / 2 - flyer.start.x - flyer.fromSize / 2) * flight.t
                                        readonly property real cy: flyer.start.y + flyer.fromSize / 2 + (flyer.end.y + flyer.toSize / 2 - flyer.start.y - flyer.fromSize / 2) * flight.t

                                        entry: flight.modelData
                                        decodeSize: Appearance.sizes.notificationBadge * 2
                                        badging: flight.t
                                        size: flyer.fromSize + (flyer.toSize - flyer.fromSize) * flight.t
                                        x: flyer.cx - flyer.size / 2
                                        y: flyer.cy - flyer.size / 2
                                        radius: flyer.size / 2 + (Appearance.rounding.normal - flyer.size / 2) * flight.t
                                        power: 2 + (Appearance.rounding.power - 2) * flight.t
                                    }

                                    StyledText {
                                        id: nameFlyer

                                        Accessible.ignored: true

                                        readonly property Item fromItem: flight.line?.nameItem ?? null
                                        readonly property Item toItem: flight.card?.headingItem ?? null
                                        readonly property point start: {
                                            flight.t;
                                            return flight.from(nameFlyer.fromItem);
                                        }
                                        readonly property point end: {
                                            flight.t;
                                            return flight.to(nameFlyer.toItem, nameFlyer.start);
                                        }

                                        x: nameFlyer.start.x + (nameFlyer.end.x - nameFlyer.start.x) * flight.t
                                        y: nameFlyer.start.y + (nameFlyer.end.y - nameFlyer.start.y) * flight.t
                                        text: flight.line?.chat ?? ""
                                        font.bold: flight.t < 0.5
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        id: holderColumn

                        width: parent.width
                        spacing: Appearance.stroke.line
                        visible: section.modelData.key === "silent" && root.holders.length > 0

                        Repeater {
                            id: holderRows

                            model: ScriptModel {
                                values: section.modelData.key === "silent" ? root.holders : []
                                objectProp: "key"
                            }

                            SilentRow {
                                id: silentRow

                                required property var modelData
                                required property int index

                                width: holderColumn.width
                                holder: modelData
                                contentLead: root.contentLead
                                joinedAbove: index > 0 || freshDeck.visible || relayBlock.visible
                                cutRound: scroller.cutItem === silentRow ? scroller.footCorner : -1
                                joinedBelow: index < root.holders.length - 1 || (section?.modelData?.groups.length ?? 0) > 0
                                onChosen: root.chosen({
                                    kind: "privacy",
                                    data: {
                                        privacy: modelData.kind
                                    }
                                })
                            }
                        }
                    }

                    AlertDeck {
                        id: deck

                        cutSlot: scroller.cutItem
                        cutRound: scroller.footCorner

                        onPlacedChanged: root.remeasure()

                        joinedTop: freshDeck.visible || relayBlock.visible || holderColumn.visible
                        width: parent.width
                        visible: section.modelData.groups.length > 0
                        groups: section.modelData.groups
                        fanned: 1
                        footed: false
                        fades: false
                        contentLead: root.contentLead
                        liftsAway: false
                        warm: root.watched || root.kept
                        unseen: !root.watched
                        briefRest: true
                        opened: root.opened
                        scroller: scroller
                        viewFrom: scroller.contentY - section.y - deck.y
                        viewSpan: root.maxHeight

                        onDismissed: entry => Notifications.forget(entry)
                        onKept: entry => Notifications.forget(entry)
                        onLifted: root.lifted()
                        onExpandAsked: entry => root.picked = entry
                        onCollapseAsked: entry => root.picked = "none"
                    }
                }
            }
        }
    }

    Button {
        id: clearButton

        anchors.right: parent.right
        anchors.rightMargin: root.contentLead
        y: root.viewHeight + Appearance.padding.small + (root.footHeight - height) / 2
        size: 0
        style: "ring"
        icon: "clear_all"
        text: "clear all"
        visible: clearShown.value > 0.01
        enabled: root.clearable && !Notifications.undoable
        opacity: clearShown.value * clearFade.value
        onClicked: root.clearAll()
    }

    Follow {
        id: clearShown

        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
        target: root.clearable ? 1 : 0
    }

    Follow {
        id: clearFade

        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
        target: Notifications.undoable ? 0.3 : 1
    }

    Item {
        id: bar

        readonly property real lit: root.below.reduce((most, p) => Math.max(most, p.shown), 0)

        x: Appearance.padding.small
        y: root.viewHeight + Appearance.padding.small + (root.footHeight - root.barHeight) / 2 * clearShown.value
        width: (clearButton.visible ? clearButton.x - Appearance.padding.small : root.width - Appearance.padding.small) - bar.x
        height: root.barHeight
        visible: root.overflows && bar.lit > 0.01
        opacity: Math.min(1, bar.lit * 3)

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.tile
        }

        Item {
            x: root.contentLead - Appearance.padding.small
            width: parent.width - x * 2
            height: parent.height
            clip: true

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    model: ScriptModel {
                        values: root.below
                        objectProp: "key"
                    }

                    Item {
                        id: chip

                        required property var modelData

                        width: (root.markSize + Appearance.padding.small) * Math.min(1, chip.modelData.shown * 2)
                        height: root.markSize
                        opacity: chip.modelData.shown

                        Item {
                            anchors.centerIn: parent
                            width: root.markSize
                            height: root.markSize
                            scale: 0.4 + 0.6 * chip.modelData.shown

                            NotificationMark {
                                visible: !!chip.modelData.entry
                                entry: chip.modelData.entry ?? null
                                size: root.markSize
                                radius: Appearance.rounding.small
                            }

                            AppMark {
                                visible: !!chip.modelData.holder
                                spec: chip.modelData.holder?.spec ?? ""
                                fallback: chip.modelData.holder?.icon ?? "apps"
                                size: root.markSize
                                color: Appearance.colour.text
                                fits: AppIcons.fits
                            }
                        }
                    }
                }
            }
        }
    }
}
