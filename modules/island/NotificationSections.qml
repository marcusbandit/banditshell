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
    property real maxHeight: 100000
    property real contentLead: Appearance.padding.card

    signal chosen(var activity)
    signal lifted

    readonly property var sections: Sections.split(root.groups, root.holders.length)
    property var picked: null
    readonly property var opened: root.picked && !root.picked.leaving ? root.picked : Sections.newest(root.groups)
    readonly property var drawn: root.placed.filter(p => p.entry && p.top - scroller.contentY < root.viewHeight && p.top + p.height - scroller.contentY > 0).map(p => p.entry)

    readonly property real markSize: Appearance.font.line.small + Appearance.padding.small
    readonly property real barHeight: root.markSize + Appearance.padding.normal * 2
    readonly property real barRoom: root.barHeight + Appearance.padding.small
    readonly property real fullHeight: list.implicitHeight
    readonly property bool overflows: root.fullHeight > root.maxHeight + 0.5
    readonly property real viewHeight: root.overflows ? Math.max(0, root.maxHeight - root.barRoom) : root.fullHeight

    implicitHeight: root.overflows ? root.maxHeight : root.fullHeight

    function foldAll(): void {
        for (let i = 0; i < sectionRepeater.count; i++) {
            sectionRepeater.itemAt(i)?.deck.foldAll();
            sectionRepeater.itemAt(i)?.relayDeck.foldAll();
            sectionRepeater.itemAt(i)?.freshDeck.foldAll();
        }
    }

    property bool relayOpen: false
    property var openThreads: []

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

    readonly property var placeKey: [list.implicitHeight, sectionRepeater.count, root.relayOpen]

    onPlaceKeyChanged: measure.restart()

    Timer {
        id: measure

        interval: 80
        onTriggered: root.placed = root.measurePlaced()
    }

    Component.onCompleted: measure.restart()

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
                        top: section.y + section.rowsTop + row.y,
                        height: row.height
                    });
            }
            if (section.freshDeck.visible)
                section.freshDeck.placed.forEach((p, n) => out.push({
                        key: `entry:${p.entry.id || `fresh:${n}`}`,
                        entry: p.entry,
                        top: section.y + section.freshDeck.y + p.top,
                        height: p.height
                    }));
            if (section.digest.visible && section.digest.newest)
                out.push({
                    key: "relay",
                    entry: section.digest.newest,
                    top: section.y + section.relayBlock.y + section.digest.y,
                    height: section.digest.height
                });
            for (const deck of [section.relayDeck, section.deck])
                if (deck.visible && (deck !== section.relayDeck || root.relayOpen))
                    deck.placed.forEach((p, n) => out.push({
                            key: `entry:${p.entry.id || `${section.modelData.key}:${n}`}`,
                            entry: p.entry,
                            top: section.y + (deck === section.relayDeck ? section.relayBlock.y + deck.parent.y : 0) + deck.y + p.top,
                            height: p.height
                        }));
        }
        return out;
    }

    readonly property var below: root.overflows ? root.placed.map(p => Object.assign({}, p, {
                shown: 1 - Sections.seen(p.top - scroller.contentY, p.height, 0, root.viewHeight)
            })).filter(p => p.shown > 0.001) : []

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

        width: root.width
        height: root.viewHeight
        contentHeight: list.implicitHeight
        interactive: root.overflows
        boundsBehavior: Flickable.StopAtBounds
        clip: root.overflows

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
                    values: root.sections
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

                    PictureOffer {
                        width: parent.width
                        visible: section.modelData.key === "messages" && ChatNetworks.offer
                        contentLead: root.contentLead
                    }

                    AlertDeck {
                        id: freshDeck

                        width: parent.width
                        visible: section.modelData.fresh.length > 0
                        groups: section.modelData.fresh
                        fanned: 1
                        footed: false
                        fades: false
                        contentLead: root.contentLead
                        liftsAway: false
                        warm: root.watched
                        briefRest: true
                        opened: root.opened
                        scroller: scroller

                        onDismissed: entry => Notifications.forget(entry)
                        onKept: entry => Notifications.forget(entry)
                        onLifted: root.lifted()
                        onExpandAsked: entry => root.picked = entry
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
                            x: Appearance.padding.small
                            width: parent.width - x * 2
                            height: parent.height
                            radius: Appearance.rounding.normal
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

                                        width: parent.width
                                    opacity: Math.max(0, Math.min(1, (relayHolder.reveal - 0.4) / 0.6))
                                    groups: section.modelData.relayed
                                    fanned: 1
                                    footed: false
                                    fades: false
                                    contentLead: root.contentLead
                                    liftsAway: false
                                    warm: root.watched
                                    briefRest: true
                                    opened: root.opened
                                    scroller: scroller
                                    hideMarks: digest.moving || !root.relayOpen
                                tileless: true
                                threads: true
                                openThreads: root.openThreads
                                onThreadToggled: key => root.openThreads = root.openThreads.includes(key) ? root.openThreads.filter(k => k !== key) : [...root.openThreads, key]

                                    onDismissed: entry => Notifications.forget(entry)
                                    onKept: entry => Notifications.forget(entry)
                                    onLifted: root.lifted()
                                    onExpandAsked: entry => root.picked = entry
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
                                    readonly property Item card: relayDeck.slotFor(flight.modelData)?.cardItem ?? null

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
                                            flyers.visible;
                                            return flight.from(flyer.fromItem);
                                        }
                                        readonly property point end: {
                                            flyers.visible;
                                            return flight.to(flyer.toItem, flyer.start);
                                        }
                                        readonly property real cx: flyer.start.x + flyer.fromSize / 2 + (flyer.end.x + flyer.toSize / 2 - flyer.start.x - flyer.fromSize / 2) * flight.t
                                        readonly property real cy: flyer.start.y + flyer.fromSize / 2 + (flyer.end.y + flyer.toSize / 2 - flyer.start.y - flyer.fromSize / 2) * flight.t

                                        entry: flight.modelData
                                        decodeSize: Appearance.sizes.notificationBadge * 2
                                        size: flyer.fromSize + (flyer.toSize - flyer.fromSize) * flight.t
                                        x: flyer.cx - flyer.size / 2
                                        y: flyer.cy - flyer.size / 2
                                        radius: flyer.size / 2 + (Appearance.rounding.normal - flyer.size / 2) * flight.t
                                        power: 2 + (Appearance.rounding.power - 2) * flight.t
                                    }

                                    StyledText {
                                        id: nameFlyer

                                        readonly property Item fromItem: flight.line?.nameItem ?? null
                                        readonly property Item toItem: flight.card?.headingItem ?? null
                                        readonly property point start: {
                                            flyers.visible;
                                            return flight.from(nameFlyer.fromItem);
                                        }
                                        readonly property point end: {
                                            flyers.visible;
                                            return flight.to(nameFlyer.toItem, nameFlyer.start);
                                        }

                                        x: nameFlyer.start.x + (nameFlyer.end.x - nameFlyer.start.x) * flight.t
                                        y: nameFlyer.start.y + (nameFlyer.end.y - nameFlyer.start.y) * flight.t
                                        width: (nameFlyer.fromItem?.width ?? 0) + ((nameFlyer.toItem?.width ?? 0) - (nameFlyer.fromItem?.width ?? 0)) * flight.t
                                        text: flight.line?.chat ?? ""
                                        font.bold: flight.t < 0.5
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }

                                    StyledText {
                                        id: previewFlyer

                                        readonly property Item fromItem: flight.line?.previewItem ?? null
                                        readonly property Item toItem: flight.card?.messageItem ?? null
                                        readonly property real fromPx: previewFlyer.fromItem?.font.pixelSize ?? Appearance.font.size.normal
                                        readonly property real toPx: Appearance.font.size.small
                                        readonly property point start: {
                                            flyers.visible;
                                            return flight.from(previewFlyer.fromItem);
                                        }
                                        readonly property point end: {
                                            flyers.visible;
                                            const at = flight.to(previewFlyer.toItem, previewFlyer.start);
                                            return Qt.point(at.x, at.y + (previewFlyer.toItem ? previewFlyer.toItem.topPadding : 0));
                                        }

                                        x: previewFlyer.start.x + (previewFlyer.end.x - previewFlyer.start.x) * flight.t
                                        y: previewFlyer.start.y + (previewFlyer.end.y - previewFlyer.start.y) * flight.t
                                        width: (previewFlyer.fromItem?.width ?? 0) + ((previewFlyer.toItem?.width ?? 0) - (previewFlyer.fromItem?.width ?? 0)) * flight.t
                                        text: flight.line?.preview ?? ""
                                        color: Appearance.colour.textDim
                                        opacity: previewFlyer.toItem?.visible ?? true ? 1 : Math.max(0, 1 - flight.t)
                                        font.pixelSize: previewFlyer.fromPx + (previewFlyer.toPx - previewFlyer.fromPx) * flight.t
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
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
                                required property var modelData
                                required property int index

                                width: holderColumn.width
                                holder: modelData
                                contentLead: root.contentLead
                                joinedAbove: index > 0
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

                        width: parent.width
                        visible: section.modelData.groups.length > 0
                        groups: section.modelData.groups
                        fanned: 1
                        footed: false
                        fades: false
                        contentLead: root.contentLead
                        liftsAway: false
                        warm: root.watched
                        briefRest: true
                        opened: root.opened
                        scroller: scroller

                        onDismissed: entry => Notifications.forget(entry)
                        onKept: entry => Notifications.forget(entry)
                        onLifted: root.lifted()
                        onExpandAsked: entry => root.picked = entry
                    }
                }
            }
        }
    }

    Item {
        id: bar

        readonly property real lit: root.below.reduce((most, p) => Math.max(most, p.shown), 0)

        x: Appearance.padding.small
        y: root.viewHeight + Appearance.padding.small
        width: root.width - Appearance.padding.small * 2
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
