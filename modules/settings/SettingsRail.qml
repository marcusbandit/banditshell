pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import "catalogue.js" as Catalogue
import "profile.js" as Profile

Item {
    id: root

    property bool tiny: false
    property bool foldable: false
    property bool folded: false

    readonly property real rowHeight: Appearance.sizes.settingsRailRow
    readonly property var hits: Catalogue.search(SettingsView.query).filter(h => Catalogue.present(h.page, SettingsState) && Catalogue.present(h.group, SettingsState))
    readonly property bool listingRecent: SettingsView.searchFocused && SettingsView.query.trim() === ""
    readonly property var recent: SettingsState.changes.slice(0, 6)
    property int hitIndex: 0
    property string pointedUid: ""
    readonly property bool hitOpen: Catalogue.hitIsOpen(root.hits, root.hitIndex, SettingsView.flash?.uid ?? "", SettingsView.current)

    onHitsChanged: root.point(Catalogue.hitIndexOf(root.hits, root.pointedUid))

    Component.onDestruction: Prompts.release(root)

    function focusSearch(): void {
        query.forceActiveFocus();
    }

    function point(i: int): void {
        root.hitIndex = i;
        root.pointedUid = root.listingRecent ? "" : root.hits[i]?.row.uid ?? "";
    }

    function openHit(i: int): void {
        if (root.listingRecent) {
            const c = root.recent[i];
            const found = c ? Catalogue.resolve(c.k) : null;
            if (found?.row)
                SettingsView.openHit({
                    page: Catalogue.PAGE_BY_ID[found.page],
                    row: found.row
                });
        } else if (root.hits[i]) {
            root.point(i);
            SettingsView.openHit(root.hits[i]);
        }
    }

    function pick(i: int): void {
        root.openHit(i);
        if (root.folded)
            SettingsView.query = "";
        query.focus = false;
    }

    Item {
        id: profile

        width: root.width
        height: root.tiny ? 40 : 56

        SquircleRect {
            anchors.fill: parent
            visible: !root.tiny
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
        }

        SettingsAvatar {
            id: face

            x: root.tiny ? (parent.width - width) / 2 : Appearance.padding.small + 2
            anchors.verticalCenter: parent.verticalCenter
            width: root.tiny ? 36 : 40
            height: width
        }

        Column {
            x: face.x + face.width + Appearance.padding.normal
            width: parent.width - x - Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.tiny
            spacing: 2

            StyledText {
                width: parent.width
                text: face.login
                font.pixelSize: Appearance.font.size.normal
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Row {
                spacing: Appearance.padding.small

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Profile.distroGlyph(SettingsState.os)
                    font.family: Appearance.font.brand
                    color: Appearance.colour.textDim
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: SettingsState.os
                    color: Appearance.colour.textFaint
                }
            }
        }
    }

    Item {
        id: field

        y: profile.height + Appearance.padding.normal
        width: root.tiny && !query.activeFocus ? 40 : root.width
        height: 40
        z: 5

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.small
            color: Appearance.colour.fillStrong
            stroke: query.activeFocus ? Appearance.colour.textDim : "transparent"
            strokeWidth: query.activeFocus ? Appearance.stroke.ring : 0
        }

        Icon {
            id: glass

            x: root.tiny && !query.activeFocus ? (parent.width - width) / 2 : Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            color: Appearance.colour.textFaint
        }

        TextInput {
            id: query

            x: glass.x + glass.width + Appearance.padding.small
            width: (count.visible ? count.x - Appearance.padding.small : clear.visible ? clear.x : parent.width - Appearance.padding.normal) - x
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.tiny || activeFocus
            clip: true

            font.family: Appearance.font.family
            font.pixelSize: Appearance.font.size.small
            renderType: Text.NativeRendering
            color: Appearance.colour.text
            selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
            selectedTextColor: Appearance.colour.text

            text: SettingsView.query
            onTextEdited: {
                root.pointedUid = "";
                SettingsView.query = text;
            }
            onActiveFocusChanged: {
                SettingsView.searchFocused = activeFocus;
                if (activeFocus)
                    Prompts.request(root);
                else
                    Prompts.release(root);
            }

            Keys.onPressed: event => {
                const n = root.listingRecent ? root.recent.length : root.hits.length;
                if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                    const next = Math.max(0, Math.min(n - 1, root.hitIndex + (event.key === Qt.Key_Down ? 1 : -1)));
                    if (root.listingRecent)
                        root.point(next);
                    else
                        root.openHit(next);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (root.listingRecent)
                        root.pick(root.hitIndex);
                    else
                        root.openHit(Catalogue.hitToOpen(root.hits, root.hitIndex, SettingsView.flash?.uid ?? "", SettingsView.current, !!(event.modifiers & Qt.ShiftModifier)));
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    if (query.text)
                        SettingsView.query = "";
                    else
                        query.focus = false;
                    event.accepted = true;
                }
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                visible: !query.text
                text: "search"
                color: Appearance.colour.textFaint
            }
        }

        MouseArea {
            anchors.fill: parent
            visible: !query.activeFocus
            cursorShape: Qt.IBeamCursor
            onClicked: query.forceActiveFocus()
        }

        StyledText {
            id: count

            x: (clear.visible ? clear.x : parent.width - Appearance.padding.normal) - width - Appearance.padding.small
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.tiny && !root.listingRecent && root.hits.length > 0
            text: `${root.hitIndex + 1} of ${root.hits.length}`
            color: Appearance.colour.textFaint
        }

        SettingsTool {
            id: clear

            x: parent.width - width - (parent.height - height) / 2
            anchors.verticalCenter: parent.verticalCenter
            visible: !!SettingsView.query && (!root.tiny || query.activeFocus)
            size: 28
            icon: "close"
            tip: "clear the search"
            onClicked: SettingsView.query = ""
        }
    }

    Flickable {
        id: list

        x: -Appearance.padding.small
        y: field.y + field.height + Appearance.padding.normal
        width: root.width + Appearance.padding.small * 2
        height: root.height - y - (fold.visible ? fold.height + Appearance.padding.small : 0)
        contentHeight: SettingsView.searching ? found.implicitHeight : tree.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        readonly property real fade: Appearance.font.line.normal * 1.5

        layer.enabled: list.contentHeight > list.height
        layer.effect: ShaderEffect {
            readonly property vector4d fades: Qt.vector4d(list.atYBeginning ? 0 : list.fade, list.atYEnd ? 0 : list.fade, height, 1)

            fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
        }

        WheelStep {
            flick: list
        }

        SquircleRect {
            id: plate

            x: Appearance.padding.small
            y: topEdge.value
            width: root.width
            height: Math.max(root.rowHeight * 0.5, bottomEdge.value - topEdge.value)
            radius: Math.min(Appearance.rounding.large, root.rowHeight / 2)
            cornerPower: Appearance.rounding.power
            color: Appearance.colour.chosen
            visible: !SettingsView.searching && glide.ready
        }

        QtObject {
            id: glide

            property bool ready: false
            property bool down: true
            property real target: tree.markY

            function snap(): void {
                topEdge.target = glide.target;
                bottomEdge.target = glide.target + root.rowHeight;
                topEdge.snap();
                bottomEdge.snap();
            }

            onTargetChanged: {
                if (!glide.ready) {
                    glide.snap();
                    glide.ready = true;
                    return;
                }
                glide.down = glide.target >= topEdge.target;
                topEdge.target = glide.target;
                bottomEdge.target = glide.target + root.rowHeight;
                if (SettingsView.reduceMotion) {
                    topEdge.snap();
                    bottomEdge.snap();
                }
            }
        }

        Spring {
            id: topEdge

            stiffness: glide.down ? 170 : 520
            damping: glide.down ? 22 : 34
            epsilon: 0.1
        }

        Spring {
            id: bottomEdge

            stiffness: glide.down ? 520 : 170
            damping: glide.down ? 34 : 22
            epsilon: 0.1
        }

        Column {
            id: tree

            x: Appearance.padding.small
            width: root.width
            visible: !SettingsView.searching

            property real markY: 0

            RailRow {
                id: homeRow

                width: parent.width
                at: homeRow.y
                icon: "home"
                label: "Home"
                on: SettingsView.home
                onClicked: SettingsView.go("home")
            }

            Repeater {
                model: Catalogue.CATS

                delegate: Column {
                    id: cat

                    required property var modelData
                    required property int index

                    readonly property bool open: SettingsView.cat?.id === cat.modelData.id

                    width: tree.width

                    RailRow {
                        id: catRow

                        width: parent.width
                        at: cat.y
                        icon: cat.modelData.icon
                        label: cat.modelData.name
                        hue: Appearance.hue.of(cat.modelData.id)
                        on: SettingsView.current === cat.modelData.id
                        lit: cat.open
                        onClicked: SettingsView.go(cat.modelData.id)
                    }

                    Item {
                        id: subs

                        width: parent.width
                        height: Math.round(column.implicitHeight * unroll.value)
                        clip: true
                        visible: height > 0.5

                        Follow {
                            id: unroll

                            target: cat.open ? 1 : 0
                            speed: Appearance.animation.revealSpeed
                            epsilon: 0.001
                        }

                        SquircleRect {
                            x: root.tiny ? 0 : Appearance.padding.normal + Appearance.font.iconSize / 2 - 1
                            y: 4
                            width: 2
                            height: Math.max(0, column.implicitHeight - 8)
                            pill: "place"
                            color: Appearance.colour.fillStronger
                            visible: !root.tiny
                            opacity: stem.value

                            Follow {
                                id: stem

                                target: cat.open ? 1 : 0
                                speed: Appearance.animation.revealSpeed
                                epsilon: Appearance.animation.fadeEpsilon
                                startsAtTarget: true
                            }
                        }

                        Column {
                            id: column

                            x: root.tiny ? 0 : Appearance.padding.large + 4
                            width: parent.width - x

                            Repeater {
                                model: cat.modelData.pages.filter(p => Catalogue.present(p, SettingsState))

                                delegate: RailRow {
                                    id: sub

                                    required property var modelData

                                    width: column.width
                                    at: cat.y + subs.y + column.y + sub.y
                                    icon: sub.modelData.icon
                                    iconScale: 0.9
                                    inset: Appearance.padding.small
                                    label: Catalogue.nameOf(sub.modelData, SettingsState)
                                    hue: Appearance.hue.of(sub.modelData.id)
                                    on: SettingsView.current === sub.modelData.id
                                    dimmed: !!sub.modelData.off && sub.modelData.off(SettingsState)
                                    onClicked: SettingsView.go(sub.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            function locate(): void {
                tree.place();
                if (!glide.ready && SettingsView.home) {
                    glide.snap();
                    glide.ready = true;
                }
            }

            function place(): void {
                const target = SettingsView.current;
                if (target === "home") {
                    tree.markY = homeRow.y;
                    return;
                }
                const home = Catalogue.PAGE_BY_ID[target]?.cat ?? "";
                let fallback = -1;
                for (let i = 0; i < children.length; i++) {
                    const c = children[i];
                    if (!c.modelData)
                        continue;
                    if (c.modelData.id === target) {
                        tree.markY = c.y;
                        return;
                    }
                    if (c.modelData.id === home)
                        fallback = c.y;
                    const pages = c.modelData.pages.filter(p => Catalogue.present(p, SettingsState));
                    const at = pages.findIndex(p => p.id === target);
                    if (at >= 0) {
                        tree.markY = c.y + root.rowHeight + Math.min(at * root.rowHeight, c.children[1].height - root.rowHeight);
                        return;
                    }
                }
                if (fallback >= 0)
                    tree.markY = fallback;
            }

            onImplicitHeightChanged: locate()
            Component.onCompleted: locate()

            Connections {
                target: SettingsView

                function onCurrentChanged(): void {
                    tree.locate();
                }
            }
        }

        Column {
            id: found

            x: Appearance.padding.small
            width: root.width
            visible: SettingsView.searching

            StyledText {
                x: Appearance.padding.normal
                width: parent.width - Appearance.padding.normal * 2
                topPadding: Appearance.padding.normal
                bottomPadding: Appearance.padding.normal
                visible: root.listingRecent ? root.recent.length > 0 : root.hits.length === 0
                text: root.listingRecent ? "changed lately" : `nothing called “${SettingsView.query.trim()}”`
                color: Appearance.colour.textFaint
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: root.listingRecent ? root.recent : root.hits

                delegate: HitRow {
                    id: hit

                    required property var modelData
                    required property int index

                    width: found.width
                    icon: root.listingRecent ? "history" : hit.modelData.page.icon
                    readonly property string place: root.listingRecent ? "" : Catalogue.hitPath(hit.modelData, SettingsState)
                    readonly property string why: root.listingRecent ? "" : Catalogue.hitWhy(hit.modelData, SettingsView.query, `${hit.label} ${hit.place}`)

                    label: hit.modelData.label
                    detail: root.listingRecent ? `${hit.modelData.from} → ${hit.modelData.to}` : ""
                    cuts: root.listingRecent ? [] : Catalogue.pathCuts(hit.place, hit.why)
                    query: root.listingRecent ? "" : SettingsView.query
                    pointed: hit.index === root.hitIndex
                    active: hit.pointed && (root.listingRecent || root.hitOpen)
                    onPicked: root.pick(hit.index)
                }
            }
        }
    }

    RailRow {
        id: fold

        y: root.height - height
        width: root.width
        visible: root.foldable
        icon: root.folded ? "left_panel_open" : "left_panel_close"
        label: "Fold this list"
        onClicked: SettingsState.foldRail(!root.folded)
    }

    component RailRow: Item {
        id: rr

        property string icon: ""
        property string label: ""
        property bool on: false
        property bool lit: false
        property bool dimmed: false
        property color hue: "transparent"
        property real iconScale: 1
        property real inset: Appearance.padding.normal
        property real at: -10000

        readonly property real covered: glide.ready && !SettingsView.searching ? Math.max(0, Math.min(bottomEdge.value, rr.at + root.rowHeight) - Math.max(topEdge.value, rr.at)) / root.rowHeight : 0

        signal clicked

        height: root.rowHeight

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
            opacity: hover.hovered && !rr.on ? 1 : 0
        }

        Icon {
            id: mark

            x: root.tiny ? (parent.width - width) / 2 : rr.inset
            anchors.verticalCenter: parent.verticalCenter
            name: rr.icon
            size: Math.round(Appearance.font.iconSize * rr.iconScale)
            fill: rr.on ? 1 : 0
            color: Appearance.blend(markTone.value, Appearance.colour.onChosen, rr.covered)
            opacity: rr.dimmed ? Appearance.opacity.disabled : 1

            FollowColour {
                id: markTone

                target: Appearance.hued && rr.hue.a > 0 && !rr.dimmed && (Appearance.huedAtRest || hover.hovered) ? rr.hue : rr.on || rr.lit || hover.hovered ? Appearance.colour.text : Appearance.colour.textDim
                speed: Appearance.animation.revealSpeed
            }
        }

        StyledText {
            x: mark.x + mark.width + Appearance.padding.normal
            width: parent.width - x - Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.tiny
            text: rr.label
            elide: Text.ElideRight
            color: Appearance.blend(labelTone.value, Appearance.colour.onChosen, rr.covered)
            opacity: rr.dimmed ? Appearance.opacity.disabled : 1

            FollowColour {
                id: labelTone

                target: rr.on || rr.lit || hover.hovered ? Appearance.colour.text : Appearance.colour.textDim
                speed: Appearance.animation.revealSpeed
            }
        }

        HoverHandler {
            id: hover
        }

        HoverTip {
            host: rr
            text: root.tiny ? rr.label : ""
            asked: hover.hovered
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                SettingsView.query = "";
                rr.clicked();
            }
        }
    }

    component HitRow: Item {
        id: hr

        property string icon: ""
        property string label: ""
        property string detail: ""
        property string query: ""
        property bool active: false
        property bool pointed: false
        property var cuts: []
        readonly property string markedLabel: Catalogue.marked(hr.label, hr.query, Appearance.colour.chosen)
        readonly property string crumbs: hr.cuts.length ? hr.cuts.find(c => ink.advanceWidth(c) <= words.width) ?? hr.cuts[hr.cuts.length - 1] : hr.detail

        signal picked

        implicitHeight: Math.max(root.rowHeight, words.implicitHeight + 12)

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: hr.active ? Appearance.colour.fillStrong : Appearance.colour.fill
            opacity: hr.active || hitHover.hovered ? 1 : 0
        }

        Icon {
            id: hitMark

            x: Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            name: hr.icon
            color: Appearance.colour.textDim
        }

        Column {
            id: words

            x: hitMark.x + hitMark.width + Appearance.padding.normal
            width: parent.width - x - Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                width: parent.width
                textFormat: Text.StyledText
                text: hr.markedLabel
                color: hr.markedLabel.indexOf("<font") >= 0 ? Appearance.colour.textDim : Appearance.colour.text
                elide: Text.ElideRight
            }

            StyledText {
                id: crumb

                width: parent.width
                textFormat: Text.StyledText
                text: Catalogue.marked(hr.crumbs, hr.query, Appearance.colour.text)
                elide: Text.ElideRight
                color: Appearance.colour.textFaint
            }
        }

        FontMetrics {
            id: ink

            font: crumb.font
        }

        HoverHandler {
            id: hitHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: hr.picked()
        }
    }
}
