pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.config
import qs.components
import qs.services
import qs.modules.controls

Item {
    id: root

    Accessible.role: Accessible.ListItem
    Accessible.name: root.wordless ? "(no message)" : root.entry?.summary || root.entry?.body || ""
    Accessible.description: [root.entry?.appName ?? "", root.age].filter(part => part !== "").join(", ")
    Accessible.onPressAction: if (root.interactive && !root.leaving)
        root.tap()

    required property var entry

    property string density: "alert"
    property bool collapses: false
    property bool keepLeaves: true
    property string family: Appearance.font.family
    property int count: 1
    property bool countOpen: false
    property bool folded: false
    property bool collapsed: false
    property var thread: []
    property bool threadOpen: false
    property bool passesWheel: false
    property bool expandsOnTap: false
    property bool markHidden: false
    property bool tileless: false
    property real cutRound: -1
    readonly property real cutPower: 2 + (Appearance.rounding.power - 2) * Math.min(1, Math.max(0, root.cutRound) / Appearance.rounding.normal)
    readonly property Item markItem: mark
    readonly property Item headingItem: heading
    readonly property Item messageItem: message
    property bool wordsHidden: false
    property real messageReveal: 1
    property bool tiled: false
    property bool joinedAbove: false
    property bool joinedBelow: false
    property bool aboveLoose: false
    property bool belowLoose: false

    property real tug: 0
    property bool hushing: false

    readonly property bool loose: swipe.dragging || swipe.flinging || root.leaving || Math.abs(swipe.shift) > Appearance.padding.hair
    readonly property real pull: swipe.dragging && Math.abs(swipe.pulled) < swipe.throwDistance ? swipe.shift : 0
    readonly property real drift: swipe.shift + tugged.value

    signal countTapped
    signal expandAsked
    signal collapseAsked
    signal released
    signal kept
    signal scrolled(real by)
    signal scrollEnded(real speed)

    readonly property bool alert: root.density === "alert"
    readonly property bool page: root.density === "page"
    readonly property bool row: root.density === "row"
    readonly property bool line: root.density === "line"
    readonly property bool roomy: root.alert || root.page
    readonly property bool interactive: !root.line

    readonly property var notification: root.entry?.notification ?? null
    readonly property bool live: root.entry?.live ?? false
    readonly property bool urgent: root.entry?.urgency === NotificationUrgency.Critical
    readonly property bool wordless: !root.entry?.appName && !root.entry?.summary && !root.entry?.body
    readonly property bool pinned: root.entry?.pinned ?? false
    readonly property bool unfolded: root.entry?.unfolded ?? false
    readonly property string age: Notifications.ageOf(root.entry?.time ?? 0)

    readonly property var actions: root.live && root.roomy ? (root.entry?.pressable(root.notification?.actions) ?? []) : []

    readonly property string appName: root.entry?.appName || "this app"
    readonly property string appMutedLabel: root.entry ? Notifications.mutedLabel(Notifications.ruleKeyFor(root.entry)) : ""
    readonly property bool appMuted: root.appMutedLabel !== ""

    property double hushAt: Date.now()
    readonly property var hushChoices: root.hushing ? Notifications.hushChoices(root.hushAt) : []

    readonly property real tileInset: root.tiled ? Appearance.padding.small : 0
    readonly property real tileGap: root.tiled ? Appearance.stroke.line : 0
    readonly property real tileBottom: root.height - root.tileGap
    readonly property real seamRadius: 0
    readonly property real topRound: root.cutRound >= 0 && !root.joinedAbove ? root.cutRound : root.seamRadius + (Appearance.rounding.normal - root.seamRadius) * topOpen.value
    readonly property real bottomRound: root.seamRadius + (Appearance.rounding.normal - root.seamRadius) * bottomOpen.value
    readonly property real pad: root.tiled ? Appearance.padding.normal : root.roomy ? Appearance.padding.card : root.row ? Appearance.padding.small : 0
    property real contentLead: -1
    readonly property real side: root.contentLead >= 0 ? Math.max(0, root.contentLead - root.tileInset) : root.pad
    readonly property real gap: Appearance.padding.normal
    readonly property real closeSize: Appearance.font.line.small + Appearance.padding.small
    readonly property real closeRoom: root.roomy ? root.closeSize + Appearance.padding.small : 0
    readonly property real markSize: root.line ? Appearance.font.line.small : root.row ? Appearance.font.line.small + Appearance.padding.small * 2 : Appearance.sizes.notificationBadge * (root.page && (root.entry?.picture ?? "") !== "" ? 2 : 1)
    readonly property real radius: Math.max(Appearance.rounding.small, Appearance.rounding.large - Appearance.padding.normal)

    readonly property real textX: root.tileInset + root.side + root.markSize + root.gap
    readonly property string attachment: root.entry?.attachment ?? ""
    readonly property real thumbSize: root.markSize * 1.5
    readonly property bool attached: root.attachment !== "" && root.alert
    readonly property int parts: (root.attachment !== "" ? 1 : 0) + ((root.entry?.shownBody ?? root.entry?.body ?? "") !== "" ? 1 : 0)
    readonly property real chipRoom: root.chipped ? headChip.width + Appearance.padding.small - root.closeRoom : 0
    readonly property real thumbRoom: root.attached ? (root.thumbSize + root.gap + Math.max(0, root.chipRoom)) * (1 - openness.value) : 0
    readonly property real textWidth: root.width - root.textX - root.side - root.tileInset - root.closeRoom - root.thumbRoom

    readonly property bool hovered: swipe.hovered
    readonly property bool handling: swipe.handling
    readonly property bool flinging: swipe.flinging
    readonly property real shiftFade: swipe.fade

    readonly property bool leaving: root.entry?.leaving ?? false

    readonly property real open: root.collapses ? Math.max(0, arrive.value - depart.value) : 1

    readonly property bool held: root.interactive && (swipe.hovered || swipe.pressed || root.pinned)

    property var holding: null

    function tap(): void {
        if (root.folded)
            root.countTapped();
        else if (root.collapsed && root.expandsOnTap)
            root.expandAsked();
        else
            Notifications.activate(root.entry);
    }

    function holdEntry(): void {
        const want = root.held ? root.entry : null;
        if (root.holding === want)
            return;
        root.holding?.release(root);
        root.holding = want;
        root.holding?.hold(root);
    }

    onHeldChanged: root.holdEntry()
    onEntryChanged: {
        root.hushing = false;
        root.holdEntry();
    }

    function hush(kind: string, until: double): void {
        root.hushing = false;
        Notifications.hush(root.entry, kind, until);
    }

    onHushingChanged: root.hushAt = Date.now()

    Timer {
        interval: 10000
        repeat: true
        running: root.hushing
        onTriggered: root.hushAt = Date.now()
    }

    function pin(on: bool): void {
        if (root.entry)
            root.entry.pinned = on;
    }

    function unfold(on: bool): void {
        if (root.entry)
            root.entry.unfolded = on;
    }

    property bool landing: false

    function settle(): void {
        threadReveal.snap();
        root.landing = picture.status === Image.Loading;
    }

    function fling(direction: int): void {
        swipe.fling(direction);
    }

    function dismissAfter(act: var): void {
        if (root.live)
            act();
        Notifications.answered(root.entry);
    }

    readonly property real naturalHeight: (root.compact ? slim.height : full.implicitHeight) + root.pad * 2 + root.tileGap * 2

    Spring {
        id: grow

        stiffness: 260
        damping: 22
        epsilon: 0.5
        target: root.naturalHeight
        Component.onCompleted: grow.snap()
    }

    Spring {
        id: openness

        stiffness: 260
        damping: 22
        epsilon: 0.002
        target: root.collapsed ? 0 : 1
        Component.onCompleted: openness.snap()
    }

    implicitHeight: root.expandsOnTap ? grow.value : root.naturalHeight

    onNaturalHeightChanged: if (root.landing || !threadReveal.settled)
        grow.snap()
    height: root.collapses ? implicitHeight * root.open : implicitHeight

    readonly property bool compact: root.row || root.line
    readonly property bool headed: root.alert && (!!root.entry?.summary || !root.entry?.body)
    readonly property bool chipped: root.headed && (root.count > 1 || root.expandsOnTap)
    readonly property bool metered: (root.entry?.progress ?? -1) >= 0

    clip: root.collapses && root.open < 0.999 || root.expandsOnTap && !grow.settled
    opacity: root.open * (1 - swipe.fade * 0.9)

    onLeavingChanged: if (!root.leaving)
        swipe.reset()

    Component.onCompleted: arrive.target = 1
    Component.onDestruction: root.holding?.release(root)

    Follow {
        id: arrive

        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
    }

    Follow {
        id: depart

        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
        target: root.leaving ? 1 : 0
    }

    Spring {
        id: tugged

        target: root.tug
        epsilon: 0.25
    }

    Follow {
        id: topOpen

        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
        target: !root.joinedAbove || root.loose || root.aboveLoose ? 1 : 0
        startsAtTarget: true
    }

    Follow {
        id: bottomOpen

        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
        target: !root.joinedBelow || root.loose || root.belowLoose ? 1 : 0
        startsAtTarget: true
    }

    Follow {
        id: glow

        speed: Appearance.animation.revealSpeed * 1.5
        epsilon: 0.005
        target: root.interactive && swipe.hovered && !swipe.moved ? 1 : 0
    }

    NotificationSwipe {
        id: swipe

        anchors.fill: parent
        z: -1
        enabled: root.interactive
        keepLeaves: root.keepLeaves
        passesWheel: root.passesWheel

        onTapped: root.tap()
        onHeld: root.pin(true)
        onReleased: root.released()
        onKept: root.kept()
        onScrolled: by => root.scrolled(by)
        onScrollEnded: speed => root.scrollEnded(speed)
    }

    Item {
        id: content

        x: root.drift
        width: root.width
        height: root.height

        SquircleRect {
            x: root.tileInset
            y: root.tileGap
            width: root.width - root.tileInset * 2
            height: root.tileBottom - root.tileGap
            topLeftRadius: root.topRound
            topRightRadius: root.topRound
            bottomLeftRadius: root.bottomRound
            bottomRightRadius: root.bottomRound
            cornerPower: root.cutRound >= 0 ? root.cutPower : Appearance.rounding.power
            color: Appearance.colour.tile
            visible: root.tiled && !root.tileless
        }

        SquircleRect {
            x: root.tileInset + root.side
            width: root.width - x * 2
            height: Math.max(1, root.tileGap)
            color: Appearance.colour.seam
            visible: root.tileless && root.joinedAbove
        }

        Loader {
            x: root.tiled ? root.tileInset : root.alert ? Appearance.padding.small : 0
            y: root.tiled ? root.tileGap : root.alert ? Appearance.padding.small : 0
            width: root.width - x * 2
            height: (root.tiled ? root.tileBottom : root.height) - y * (root.tiled ? 1 : 2)
            opacity: root.page ? 1 : glow.value
            visible: root.interactive && opacity > 0.01
            active: visible

            sourceComponent: SquircleRect {
                radius: root.radius
                topLeftRadius: root.tiled ? root.topRound : root.radius
                topRightRadius: root.tiled ? root.topRound : root.radius
                bottomLeftRadius: root.tiled ? root.bottomRound : root.radius
                bottomRightRadius: root.tiled ? root.bottomRound : root.radius
                color: swipe.pressed && !swipe.moved || root.pinned ? Appearance.colour.fillStrong : Appearance.colour.fill
            }
        }

        Item {
            id: slim

            x: root.side
            y: root.pad
            width: root.width - root.side * 2
            height: root.markSize
            visible: root.compact

            Loader {
                anchors.fill: parent
                active: root.compact

                sourceComponent: Item {
                    NotificationMark {
                        id: slimMark

                        size: root.markSize
                        radius: Appearance.rounding.small
                        entry: root.entry
                    }

                    StyledText {
                        id: slimTail

                        Accessible.ignored: true

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.row
                        text: root.entry?.appName ? (root.age ? `${root.entry.appName} · ${root.age}` : root.entry.appName) : root.age
                        color: Appearance.colour.textFaint
                        font.family: root.family
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width / 3)
                        horizontalAlignment: Text.AlignRight
                    }

                    StyledText {
                        Accessible.ignored: true

                        anchors.left: slimMark.right
                        anchors.leftMargin: root.gap
                        anchors.right: slimTail.visible ? slimTail.left : parent.right
                        anchors.rightMargin: slimTail.visible ? root.gap : 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.wordless ? "(no message)" : (root.entry?.summary || root.entry?.body || "")
                        color: root.wordless ? Appearance.colour.textFaint : Appearance.colour.text
                        font.family: root.family
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Item {
            id: full

            x: root.tileInset + root.side
            y: root.tileGap + root.pad
            width: root.width - (root.tileInset + root.side) * 2
            implicitHeight: Math.max(mark.height + (fold.visible ? Appearance.padding.small + fold.height : 0), words.implicitHeight)
            visible: root.roomy

            NotificationMark {
                id: mark

                size: root.markSize
                decodeSize: Math.max(root.markSize, Appearance.sizes.notificationBadge * 2)
                entry: root.entry
                opacity: root.markHidden ? 0 : 1
                scale: 1 + 0.06 * glow.value
            }

            Loader {
                id: fold

                anchors.horizontalCenter: mark.horizontalCenter
                anchors.top: mark.bottom
                anchors.topMargin: Appearance.padding.small

                active: root.page
                visible: root.page && (message.foldable || (headline.item?.foldable ?? false))

                sourceComponent: Expander {
                    open: root.unfolded

                    onToggled: root.unfold(!root.unfolded)
                }
            }

            SquircleImage {
                id: picture

                readonly property real t: openness.value
                readonly property real fromX: full.width - root.closeRoom - root.thumbSize - Math.max(0, root.chipRoom)
                readonly property real toX: words.x + inline.x
                readonly property real toY: words.y + inline.y

                x: picture.fromX + (picture.toX - picture.fromX) * picture.t
                y: picture.toY * picture.t
                width: root.thumbSize + (inline.across - root.thumbSize) * picture.t
                height: root.thumbSize + (inline.fullHeight - root.thumbSize) * picture.t
                decodeWidth: Math.max(inline.across, root.thumbSize)
                decodeHeight: Math.max(root.markSize * 6, root.thumbSize)
                z: 1
                visible: root.attached
                source: root.attached ? root.attachment : ""
                radius: Appearance.rounding.small

                onStatusChanged: if (picture.status !== Image.Loading)
                    Qt.callLater(() => root.landing = false)
            }

            Column {
                id: words

                x: root.markSize + root.gap
                y: root.expandsOnTap ? 0 : Math.max(0, (root.markSize - Math.min(root.markSize, implicitHeight)) / 2)
                width: root.textWidth
                spacing: Appearance.padding.small / 2

                Item {
                    id: headRow

                    readonly property bool inline: root.headed
                    readonly property real ageRoom: headRow.inline ? Math.max(0, headChip.room - root.thumbRoom) : Math.max(ageText.text ? ageText.implicitWidth : 0, root.roomy ? root.closeSize : 0)
                    readonly property real room: headRow.width - (headRow.ageRoom ? headRow.ageRoom + Appearance.padding.small : 0) - (pinMark.visible ? pinMark.width + Appearance.padding.small : 0)

                    width: parent.width
                    height: Math.max(Appearance.font.line.small, root.page ? headline.implicitHeight : 0, root.headed ? heading.implicitHeight : 0)

                    StyledText {
                        id: ageText

                        Accessible.ignored: true

                        x: headRow.inline ? Math.min(heading.implicitWidth, heading.width) : headRow.width - width
                        anchors.top: parent.top
                        height: Appearance.font.line.small
                        verticalAlignment: Text.AlignVCenter
                        text: headRow.inline && root.age ? `\u2009\u2022\u2009${root.age}` : root.age
                        color: Appearance.colour.textFaint
                        font.family: root.family
                        opacity: root.roomy && !headRow.inline ? 1 - hushButton.shown : 1
                    }

                    Item {
                        id: headChip

                        Accessible.role: Accessible.Button
                        Accessible.name: root.count > 1 ? root.countOpen ? "Show fewer" : `Show all ${root.count}` : root.collapsed ? "Show more" : "Show less"
                        Accessible.onPressAction: if (headChip.visible)
                            headChip.toggle()

                        function toggle(): void {
                            if (root.count > 1)
                                root.countTapped();
                            else if (root.collapsed)
                                root.expandAsked();
                            else
                                root.collapseAsked();
                        }

                        readonly property real room: root.chipped ? headChip.width : 0

                        anchors.right: parent.right
                        anchors.rightMargin: -root.closeRoom - root.thumbRoom + glow.value * (root.closeSize * 2 + Appearance.padding.small * 1.5)
                        anchors.top: parent.top
                        width: (chipCount.text !== "" ? chipCount.implicitWidth : 0) + chipMark.width + Appearance.padding.small * (chipCount.text !== "" ? 2 : 1)
                        height: Appearance.font.line.small
                        visible: root.chipped

                        SquircleRect {
                            anchors.fill: parent
                            pill: "object"
                            color: chipArea.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                        }

                        StyledText {
                            id: chipCount

                            Accessible.ignored: true

                            x: Appearance.padding.small
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.count > 1 ? root.count : root.parts > 1 ? root.parts : ""
                            font.family: root.family
                        }

                        Icon {
                            id: chipMark

                            anchors.left: chipCount.right
                            anchors.verticalCenter: parent.verticalCenter
                            name: "expand_more"
                            size: Appearance.font.size.small
                            rotation: (root.count > 1 ? root.countOpen : !root.collapsed) ? 180 : 0
                            color: Appearance.colour.textDim
                        }

                        MouseArea {
                            id: chipArea

                            Accessible.ignored: true

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: headChip.toggle()
                        }
                    }

                    Icon {
                        id: pinMark

                        anchors.right: parent.right
                        anchors.rightMargin: headRow.ageRoom ? headRow.ageRoom + Appearance.padding.small : 0
                        anchors.verticalCenter: ageText.verticalCenter
                        name: "push_pin"
                        size: Appearance.font.size.small
                        fill: 1
                        color: Appearance.colour.text
                        opacity: root.pinned ? 1 : root.keepLeaves ? 0 : Math.min(1, Math.max(0, -swipe.pulled / Math.max(1, swipe.throwDistance)))
                        visible: opacity > 0.01
                    }

                    Loader {
                        id: headline

                        width: headRow.room
                        active: root.page && (root.wordless || !!root.entry?.summary)
                        visible: headline.active

                        sourceComponent: FoldedText {
                            full: root.wordless ? "(no message)" : (root.entry?.summary ?? "")
                            color: root.wordless ? Appearance.colour.textFaint : Appearance.colour.text
                            font.pixelSize: Appearance.font.size.normal
                            font.family: root.family
                            unfolded: root.unfolded
                            lines: 4
                        }
                    }

                    StyledText {
                        id: heading

                        Accessible.ignored: true

                        opacity: root.wordsHidden ? 0 : 1

                        width: headRow.inline ? Math.max(0, headRow.room - ageText.implicitWidth) : headRow.room
                        visible: root.headed
                        text: root.entry?.summary || (!root.entry?.body ? "(no message)" : "")
                        font.family: root.family
                        wrapMode: Text.Wrap
                        maximumLineCount: root.collapsed ? 1 : 2
                        elide: Text.ElideRight
                    }
                }

                Item {
                    id: inline

                    readonly property real across: Math.min(words.width + root.thumbRoom, root.markSize * 5)
                    readonly property real ratio: picture.implicitSourceWidth > 0 ? picture.implicitSourceHeight / picture.implicitSourceWidth : 1
                    readonly property real fullHeight: Math.min(inline.across * inline.ratio, root.markSize * 6)

                    width: inline.across
                    height: root.attached ? inline.fullHeight * openness.target : 0
                    visible: root.attached
                }

                Item {
                    id: meter

                    readonly property real pct: root.entry?.progress ?? -1

                    width: parent.width
                    visible: root.metered
                    height: root.metered ? gaugeRow.implicitHeight + Appearance.padding.small : 0

                    Follow {
                        id: chase

                        target: meter.pct
                        speed: Appearance.animation.revealSpeed
                    }

                    Component.onCompleted: chase.snap()

                    Loader {
                        id: gaugeRow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        active: root.metered

                        sourceComponent: Item {
                            implicitHeight: Math.max(gauge.implicitHeight, figure.implicitHeight)

                            Gauge {
                                id: gauge

                                anchors.left: parent.left
                                anchors.right: figure.left
                                anchors.rightMargin: Appearance.padding.small
                                anchors.verticalCenter: parent.verticalCenter

                                value: chase.value / 100
                            }

                            StyledText {
                                id: figure

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter

                                text: `${Math.round(meter.pct)}%`
                                color: Appearance.colour.textDim
                                font.family: root.family
                            }
                        }
                    }
                }

                Item {
                    id: threadBox

                    readonly property real reveal: Math.max(0, threadReveal.value)

                    width: parent.width + root.closeRoom
                    height: threadList.implicitHeight * threadBox.reveal
                    visible: root.thread.length > 0 && threadBox.height > 0.5
                    clip: true

                    Spring {
                        id: threadReveal

                        stiffness: root.threadOpen ? 260 : 420
                        damping: root.threadOpen ? 22 : 34
                        epsilon: 0.002
                        target: root.threadOpen ? 1 : 0
                    }

                    Column {
                        id: threadList

                        y: threadBox.height - threadList.implicitHeight
                        width: parent.width
                        spacing: Appearance.padding.normal
                        topPadding: Appearance.padding.small
                        opacity: Math.min(1, threadBox.reveal * 1.5)

                        Repeater {
                            model: root.thread

                            Item {
                                id: said

                                Accessible.role: Accessible.ListItem
                                Accessible.name: said.modelData.spoken?.who ?? ""
                                Accessible.description: said.modelData.spoken?.text ?? ""

                                required property var modelData
                                required property int index

                                readonly property real face: Appearance.font.line.small + Appearance.padding.small

                                width: threadList.width
                                height: Math.max(said.face, saidWords.implicitHeight)

                                SquircleImage {
                                    id: saidFace

                                    width: said.face
                                    height: said.face
                                    source: said.modelData.chatSenderFace ?? ""
                                    radius: said.face / 2
                                    power: 2
                                    visible: saidFace.source !== ""
                                }

                                Column {
                                    id: saidWords

                                    anchors.left: saidFace.right
                                    anchors.leftMargin: Appearance.padding.normal
                                    anchors.right: parent.right
                                    spacing: Appearance.padding.hair

                                    StyledText {
                                        Accessible.ignored: true

                                        width: parent.width
                                        text: said.modelData.spoken?.who ?? ""
                                        font.bold: true
                                        font.pixelSize: Appearance.font.size.small
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        Accessible.ignored: true

                                        width: parent.width
                                        text: said.modelData.spoken?.text ?? ""
                                        color: Appearance.colour.textDim
                                        font.pixelSize: Appearance.font.size.small
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 3
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                }

                FoldedText {
                    id: message

                    opacity: root.messageReveal * Math.max(0, Math.min(1, 1 - threadReveal.value * 1.5))

                    width: parent.width + (root.thumbRoom > 0.5 ? 0 : root.closeRoom)
                    visible: !!(root.entry?.shownBody ?? root.entry?.body) && !root.threadOpen

                    full: root.entry?.shownBody ?? root.entry?.body ?? ""
                    brief: root.entry?.brief ?? ""
                    textFormat: Text.StyledText
                    unfolded: root.page && root.unfolded

                    font.pixelSize: Appearance.font.size.small
                    font.family: root.family
                    color: Appearance.colour.textDim
                    topPadding: Appearance.padding.small / 2

                    lines: root.page ? 12 : root.collapsed ? 1 : root.expandsOnTap ? 8 : 2
                }

                Item {
                    id: who

                    width: parent.width + root.closeRoom
                    height: Appearance.font.line.small + Appearance.padding.small / 2
                    visible: !headRow.inline && root.count > 1 || !!root.entry?.appName && !root.collapsed && !root.entry?.relayed

                    Item {
                        id: tally

                        Accessible.role: Accessible.Button
                        Accessible.name: root.countOpen ? "Show fewer" : `Show all ${root.count}`
                        Accessible.onPressAction: if (tally.visible)
                            root.countTapped()

                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        width: tally.visible ? tallyLoader.item?.implicitWidth ?? 0 : 0
                        height: Appearance.font.line.small
                        visible: root.count > 1 && !headRow.inline

                        Loader {
                            id: tallyLoader

                            anchors.fill: parent
                            active: tally.visible

                            sourceComponent: Item {
                                implicitWidth: tallyCount.implicitWidth + tallyMark.width + Appearance.padding.small * 2

                                SquircleRect {
                                    anchors.fill: parent
                                    pill: "object"
                                    color: tallyArea.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                                }

                                StyledText {
                                    id: tallyCount

                                    Accessible.ignored: true

                                    x: Appearance.padding.small
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: root.count
                                    font.family: root.family
                                }

                                Icon {
                                    id: tallyMark

                                    anchors.left: tallyCount.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "expand_more"
                                    size: Appearance.font.size.small
                                    rotation: root.countOpen ? 180 : 0
                                    color: Appearance.colour.textDim
                                }

                                MouseArea {
                                    id: tallyArea

                                    Accessible.ignored: true

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: root.countTapped()
                                }
                            }
                        }
                    }

                    StyledText {
                        Accessible.ignored: true

                        anchors.left: parent.left
                        anchors.right: tally.visible ? tally.left : parent.right
                        anchors.rightMargin: Appearance.padding.small
                        anchors.verticalCenter: tally.verticalCenter
                        text: root.entry?.relayed ? "" : root.entry?.appName ?? ""
                        color: root.urgent ? Appearance.colour.alarm : Appearance.colour.textFaint
                        font.family: root.family
                        elide: Text.ElideRight
                    }
                }

                Flow {
                    id: buttons

                    width: parent.width + root.closeRoom
                    visible: root.actions.length > 0 && !root.collapsed
                    topPadding: Appearance.padding.normal
                    spacing: Appearance.padding.small

                    Repeater {
                        model: root.actions

                        delegate: Button {
                            required property var modelData

                            size: 0
                            text: modelData.text
                            width: Math.min(implicitWidth, buttons.width)

                            onClicked: root.dismissAfter(() => modelData.invoke())
                        }
                    }
                }

                Item {
                    id: reply

                    readonly property bool shown: root.page && root.live && (root.entry?.canReply ?? false)

                    width: parent.width + root.closeRoom
                    visible: reply.shown
                    height: reply.shown ? (replyBox.item?.implicitHeight ?? 0) + Appearance.padding.normal : 0

                    Loader {
                        id: replyBox

                        anchors.fill: parent
                        active: reply.shown

                        sourceComponent: Item {
                            id: composer

                            implicitHeight: send.height

                            function submit(): void {
                                const said = input.text.trim();
                                if (said && Notifications.reply(root.entry, said))
                                    input.text = "";
                            }

                            SquircleRect {
                                anchors.left: parent.left
                                anchors.right: send.left
                                anchors.rightMargin: Appearance.padding.small
                                anchors.bottom: parent.bottom
                                height: send.height
                                radius: Appearance.rounding.small
                                color: Appearance.colour.fillStrong

                                TextInput {
                                    id: input

                                    Accessible.role: Accessible.EditableText
                                    Accessible.name: replyHint.text
                                    Accessible.editable: true
                                    Accessible.focusable: true

                                    anchors.fill: parent
                                    anchors.leftMargin: Appearance.padding.normal
                                    anchors.rightMargin: Appearance.padding.normal
                                    verticalAlignment: TextInput.AlignVCenter
                                    clip: true

                                    font.family: root.family
                                    font.pixelSize: Appearance.font.size.small
                                    renderType: Text.NativeRendering
                                    color: Appearance.colour.text
                                    selectionColor: Appearance.colour.chosen
                                    selectedTextColor: Appearance.colour.onChosen

                                    onAccepted: composer.submit()
                                    onActiveFocusChanged: if (!input.activeFocus)
                                        Prompts.release(input)
                                    Keys.onEscapePressed: input.focus = false
                                    Component.onDestruction: Prompts.release(input)

                                    StyledText {
                                        id: replyHint

                                        Accessible.ignored: true

                                        anchors.verticalCenter: parent.verticalCenter
                                        visible: !input.text && !input.activeFocus
                                        text: root.entry?.replyPlaceholder ?? "Reply"
                                        color: Appearance.colour.textFaint
                                        font.family: root.family
                                    }

                                    TapHandler {
                                        onTapped: {
                                            Prompts.request(input);
                                            Qt.callLater(input.forceActiveFocus);
                                        }
                                    }
                                }
                            }

                            Button {
                                id: send

                                Accessible.name: "Send reply"

                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                size: 0
                                icon: "send"
                                interactive: input.text.trim() !== ""

                                onClicked: composer.submit()
                            }
                        }
                    }
                }

                Column {
                    id: hushPanel

                    width: parent.width + root.closeRoom
                    visible: root.hushing && root.roomy
                    topPadding: Appearance.padding.normal
                    spacing: Appearance.padding.small

                    Repeater {
                        model: !root.hushing ? [] : [
                            {
                                label: "Remind me",
                                timed: root.hushChoices.map(c => ["snooze", c.until, c.text, c.detail]),
                                lasting: []
                            },
                            {
                                label: root.appMuted ? `${root.appName} muted ${root.appMutedLabel}` : `Mute ${root.appName}`,
                                timed: root.appMuted ? [["unmute", 0, "unmute", ""]] : root.hushChoices.map(c => ["mute", c.until, c.text, c.detail]),
                                lasting: root.appMuted ? [] : [["mute", 0, "until I unmute", ""]]
                            }
                        ]

                        delegate: Column {
                            id: group

                            required property var modelData

                            width: hushPanel.width
                            spacing: Appearance.padding.small / 2

                            StyledText {
                                width: group.width
                                text: group.modelData.label
                                color: Appearance.colour.textDim
                                font.family: root.family
                                elide: Text.ElideRight
                            }

                            Repeater {
                                model: [group.modelData.timed, group.modelData.lasting].filter(line => line.length > 0)

                                delegate: Flow {
                                    id: line

                                    required property var modelData
                                    required property int index

                                    width: group.width
                                    topPadding: line.index > 0 ? Appearance.padding.small : 0
                                    spacing: Appearance.padding.small

                                    Repeater {
                                        model: line.modelData

                                        delegate: Button {
                                            required property var modelData

                                            size: 0
                                            style: "ring"
                                            text: modelData[2]
                                            detail: modelData[3]
                                            onClicked: root.hush(modelData[0], modelData[1])
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component CornerButton: Item {
        id: corner

        Accessible.role: Accessible.Button
        Accessible.name: corner.title
        Accessible.checked: corner.on
        Accessible.onPressAction: if (corner.enabled)
            corner.clicked()

        property string icon: ""
        property string title: ""
        property bool on: false
        property real shown: 1

        signal clicked

        Loader {
            anchors.fill: parent
            opacity: corner.shown
            visible: opacity > 0.01
            active: visible

            sourceComponent: Item {
                Follow {
                    id: cornerScale

                    speed: Appearance.animation.revealSpeed * 1.5
                    epsilon: 0.001
                    target: cornerArea.pressed ? Appearance.press.ring : cornerArea.containsMouse ? Appearance.press.ringHover : 1
                }

                Component.onCompleted: cornerScale.snap()

                SquircleRect {
                    anchors.fill: parent
                    pill: "object"
                    color: corner.on ? Appearance.colour.chosen : cornerArea.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
                    scale: cornerScale.value
                }

                Icon {
                    anchors.centerIn: parent
                    name: corner.icon
                    size: Appearance.font.size.small
                    color: corner.on ? Appearance.colour.onChosen : cornerArea.containsMouse ? Appearance.colour.text : Appearance.colour.textDim
                }

                MouseArea {
                    id: cornerArea

                    Accessible.ignored: true

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: corner.clicked()
                }

                FloatingTooltip {
                    x: corner.width - width
                    y: corner.height + gap
                    text: corner.title
                    shown: cornerArea.containsMouse
                }
            }
        }
    }

    CornerButton {
        id: close

        Accessible.ignored: !root.roomy

        x: root.drift + root.width - root.tileInset - root.side - width + Appearance.padding.small / 2
        y: root.tileGap + root.pad - Appearance.padding.small / 2
        width: root.closeSize
        height: root.closeSize
        icon: "close"
        title: "Dismiss"
        shown: root.roomy ? glow.value : 0

        onClicked: root.fling(1)
    }

    CornerButton {
        id: hushButton

        Accessible.ignored: !root.roomy
        Accessible.checkable: true

        x: close.x - Appearance.padding.small * 1.5 - width
        y: close.y
        width: root.closeSize
        height: root.closeSize
        icon: "snooze"
        title: "Remind me or mute"
        on: root.hushing
        shown: !root.roomy ? 0 : root.hushing ? 1 : glow.value

        onClicked: root.hushing = !root.hushing
    }
}
