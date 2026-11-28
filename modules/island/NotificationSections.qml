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
                    spacing: Appearance.padding.small

                    StyledText {
                        x: root.contentLead
                        text: section.modelData.title
                        color: Appearance.colour.textFaint
                        font.pixelSize: Appearance.font.size.small
                    }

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
                                height: relayDeck.implicitHeight * relayHolder.reveal
                                visible: relayHolder.reveal > 0.001 && section.modelData.relayed.length > 0
                                clip: relayHolder.reveal < 0.999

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
                                    hideMarks: digest.opening < 0.999
                                tileless: true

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
                            visible: flyers.t > 0.001 && flyers.t < 0.999

                            Repeater {
                                model: digest.flying

                                NotificationMark {
                                    id: flyer

                                    required property var modelData

                                    readonly property Item from: digest.faceFor(flyer.modelData)
                                    readonly property Item to: relayDeck.slotFor(flyer.modelData)?.markItem ?? null
                                    readonly property real fromSize: flyer.from?.width ?? 0
                                    readonly property real toSize: flyer.to?.width ?? flyer.fromSize
                                    readonly property point fromCentre: {
                                        flyers.visible;
                                        if (!flyer.from)
                                            return Qt.point(0, 0);
                                        const at = flyer.from.mapToItem(digest, 0, 0);
                                        return Qt.point(at.x + flyer.fromSize / 2, at.y + Appearance.padding.normal * digest.opening + flyer.fromSize / 2);
                                    }
                                    readonly property point toCentre: {
                                        flyers.visible;
                                        if (!flyer.to)
                                            return flyer.fromCentre;
                                        const at = flyer.to.mapToItem(relayDeck, 0, 0);
                                        return Qt.point(at.x + flyer.toSize / 2, digest.openHeight + at.y + flyer.toSize / 2);
                                    }

                                    entry: flyer.modelData
                                    decodeSize: Appearance.sizes.notificationBadge * 2
                                    visible: !!flyer.from
                                    size: flyer.fromSize + (flyer.toSize - flyer.fromSize) * flyers.t
                                    x: flyer.fromCentre.x + (flyer.toCentre.x - flyer.fromCentre.x) * flyers.t - flyer.size / 2
                                    y: flyer.fromCentre.y + (flyer.toCentre.y - flyer.fromCentre.y) * flyers.t - flyer.size / 2
                                    radius: flyer.size / 2 + (Appearance.rounding.normal - flyer.size / 2) * flyers.t
                                    power: 2 + (Appearance.rounding.power - 2) * flyers.t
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
