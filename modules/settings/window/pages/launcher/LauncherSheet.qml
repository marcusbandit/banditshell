pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "scenes.js" as Scenes
import "../../../catalogue.js" as Catalogue

Item {
    id: root

    required property string scene
    required property string changed
    required property bool letters
    required property bool legible
    required property var box
    required property real full
    required property color ink
    required property color faint

    readonly property real icon: SettingsState.v(root.letters ? "alphabetIcon" : "launcherIcon")
    readonly property real pitch: root.letters ? root.icon + Appearance.padding.normal : root.box.pitch
    readonly property real edge: Appearance.padding.large

    readonly property var changedRow: Catalogue.ROW_BY_KEY[root.changed] ?? null
    readonly property var changedValue: root.changed ? SettingsState.v(root.changed) : undefined
    readonly property var kinds: Scenes.kindsIn(LauncherStage.tabRows).map(r => r.k)
    readonly property var found: Scenes.results(root.kinds, k => !!SettingsState.v(k), root.changed, root.changedValue, root.changedRow ? Catalogue.show(root.changedRow, root.changedValue, SettingsState) : "")

    readonly property string engine: Catalogue.show(Catalogue.ROW_BY_KEY.webSearch, SettingsState.v("webSearch"), SettingsState)

    readonly property var stars: Apps.starredApps.slice(0, 12)
    readonly property var pins: !SettingsState.v("listPinned") ? [] : root.stars.length ? root.stars : [null, null, null, null, null, null]
    readonly property var recents: {
        if (!SettingsState.v("listRecents"))
            return [];
        const used = Apps.recent(6, root.stars);
        return used.length ? used : [null, null, null, null];
    }
    readonly property bool grid: root.pins.length + root.recents.length > 0

    readonly property var rows: {
        if (root.scene === "nothing")
            return Object.keys(Scenes.FALLBACKS).filter(k => SettingsState.v(k)).map(k => ({
                        icon: Scenes.FALLBACKS[k].icon,
                        result: k === "fallbackTerminal" ? `Run ${Scenes.UNKNOWN}` : `Search ${k === "fallbackWeb" ? root.engine : Scenes.FALLBACKS[k].name}`,
                        detail: ""
                    }));
        if (root.scene === "clipboard") {
            if (!SettingsState.v("clip"))
                return [];
            const days = SettingsState.v("clipDays");
            const act = SettingsState.v("clipEnter") === "copy" ? "Enter copies" : "Enter pastes";
            const skipped = Scenes.apps(SettingsState.v("clipIgnore")).length;
            const kept = [["content_paste", "Example Street 12", act, 0], ["link", "https://example.com", "2 hours ago", 0.1], ["image", "Screenshot", "5 days ago", 5], ["notes", "Shopping list", "3 weeks ago", 21], ["notes", "Old draft", "2 months ago", 60]];
            if (!skipped)
                kept.splice(1, 0, ["password", "A saved password", "1 hour ago", 0]);
            return kept.filter(k => !days || k[3] < days).map(k => ({
                        icon: k[0],
                        result: k[1],
                        detail: k[2]
                    }));
        }
        if (root.scene === "results")
            return root.found.rows;
        if (root.scene === "open" && !root.grid)
            return Apps.visible.slice(0, 10).map(e => ({
                        mark: AppIcons.markFor(e.id, "colour"),
                        result: e.name ?? "",
                        detail: e.genericName ?? ""
                    }));
        return [];
    }
    readonly property string heading: root.scene === "nothing" ? "Elsewhere" : root.scene === "clipboard" ? "Clipboard history" : ""
    readonly property string query: root.scene === "nothing" ? Scenes.UNKNOWN : root.scene === "results" ? root.found.query : root.scene === "clipboard" ? "clip" : root.scene === "ask" ? "why is the sky blue" : ""

    height: root.letters ? root.full : list.y + list.height + root.edge

    Item {
        id: field

        x: root.edge
        y: root.letters ? root.full - height - root.edge : root.edge
        width: root.width - root.edge * 2
        height: Appearance.font.line.normal

        Icon {
            id: glass

            x: Appearance.padding.normal + ((root.letters ? Appearance.font.iconSize : root.icon) - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            size: Appearance.font.size.normal
            color: Appearance.colour.textDim
        }

        MiniText {
            anchors.verticalCenter: parent.verticalCenter
            x: Appearance.padding.normal * 2 + (root.letters ? Appearance.font.iconSize : root.icon)
            text: root.query || "Search"
            legible: root.legible
            ink: root.query ? root.ink : Appearance.colour.textDim
        }
    }

    Rectangle {
        visible: !root.letters
        x: root.edge
        y: field.y + field.height + Appearance.padding.normal
        width: root.width - root.edge * 2
        height: 2
        color: SettingsLook.line
    }

    Column {
        id: list

        x: root.edge
        y: field.y + field.height + Appearance.padding.normal * 2
        width: root.width - root.edge * 2
        visible: !root.letters

        MiniText {
            visible: root.heading !== ""
            x: Appearance.padding.normal
            height: root.box.header
            text: root.heading
            legible: root.legible
            big: false
            ink: Appearance.colour.textDim
        }

        MiniGrid {
            width: parent.width
            visible: root.scene === "open" && root.pins.length > 0
            apps: root.pins
            glyph: "keep"
            icon: Math.round(root.icon * 1.75)
        }

        Rectangle {
            visible: root.scene === "open" && root.pins.length > 0 && root.recents.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.7
            height: 2
            color: SettingsLook.line
        }

        MiniGrid {
            width: parent.width
            visible: root.scene === "open" && root.recents.length > 0
            apps: root.recents
            glyph: "history"
            icon: Math.round(root.icon * 1.75)
        }

        Item {
            visible: root.scene === "ask"
            width: parent.width
            height: answer.height + Appearance.padding.large * 2

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.normal
                color: Appearance.colour.fillStrong
            }

            Column {
                id: answer

                x: Appearance.padding.large
                y: Appearance.padding.large
                width: parent.width - x * 2
                spacing: Appearance.padding.normal

                Row {
                    spacing: Appearance.padding.normal

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: SettingsState.v("aiOn") ? "auto_awesome" : "block"
                        fill: 1
                        size: root.icon * 0.8
                        color: root.ink
                    }

                    MiniText {
                        anchors.verticalCenter: parent.verticalCenter
                        room: answer.width - root.icon - Appearance.padding.normal
                        text: !SettingsState.v("aiOn") ? "No answers" : [Catalogue.show(Catalogue.ROW_BY_KEY.aiBackend, SettingsState.v("aiBackend"), SettingsState).split(",")[0], SettingsState.v("aiModel")].filter(Boolean).join(", ")
                        legible: root.legible
                        bold: true
                        ink: root.ink
                    }
                }

                Repeater {
                    model: SettingsState.v("aiOn") ? ["Air scatters blue light the most,", "so the sky glows blue by day."] : []

                    delegate: MiniText {
                        required property string modelData

                        room: answer.width
                        text: modelData
                        legible: root.legible
                        ink: root.ink
                    }
                }

                MiniText {
                    visible: SettingsState.v("aiOn") && SettingsState.v("aiWeb") && ["claude", "codex"].includes(SettingsState.v("aiBackend"))
                    text: "example.com, example.org"
                    legible: root.legible
                    big: false
                    ink: Appearance.colour.textDim
                }
            }
        }

        MiniText {
            visible: root.rows.length === 0 && (root.scene === "nothing" || root.scene === "results" || root.scene === "clipboard")
            x: Appearance.padding.normal
            height: root.pitch
            text: root.scene === "clipboard" ? "Not saving" : "Nothing matches"
            legible: root.legible
            ink: Appearance.colour.textDim
        }

        Repeater {
            model: root.rows

            delegate: MiniRow {
                required property var modelData
                required property int index

                width: list.width
                height: root.pitch
                iconSize: root.icon
                icon: modelData.icon ?? ""
                mark: modelData.mark ?? ""
                result: modelData.result
                detail: modelData.detail ?? ""
                chosen: index === 0
                legible: root.legible
            }
        }
    }

    Item {
        id: alphabet

        readonly property int most: SettingsState.v("alphabetFavourites")
        readonly property var lines: {
            const out = [];
            let room = field.y - root.edge * 2;
            const sectionTall = Appearance.font.size.large + Appearance.padding.large;
            const add = (entry, section) => {
                const tall = section ? sectionTall : root.pitch;
                if (room < tall)
                    return false;
                room -= tall;
                out.push({
                    entry,
                    section
                });
                return true;
            };
            const stars = Apps.pinned(alphabet.most);
            if (stars.length) {
                add(null, "star");
                stars.forEach(e => add(e, ""));
            }
            let letter = "";
            for (const e of Apps.visible.slice().sort((a, b) => (a.name ?? "").localeCompare(b.name ?? ""))) {
                const at = (e.name ?? "").charAt(0).toUpperCase();
                if (at !== letter && !add(null, at))
                    break;
                letter = at;
                if (!add(e, ""))
                    break;
            }
            return out;
        }

        anchors.fill: parent
        visible: root.letters

        Column {
            x: root.edge
            y: root.edge
            width: parent.width - root.edge * 2 - 44

            Repeater {
                model: alphabet.visible ? alphabet.lines : []

                delegate: Item {
                    id: line

                    required property var modelData
                    required property int index

                    width: parent?.width ?? 0
                    height: line.modelData.section ? Appearance.font.size.large + Appearance.padding.large : root.pitch

                    Icon {
                        visible: line.modelData.section === "star"
                        anchors.verticalCenter: parent.verticalCenter
                        name: "star"
                        fill: 1
                        size: Appearance.font.size.large
                        color: root.ink
                    }

                    MiniText {
                        visible: line.modelData.section !== "star" && line.modelData.section !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData.section
                        legible: true
                        bold: true
                        ink: root.ink
                    }

                    MiniRow {
                        visible: !line.modelData.section
                        x: Appearance.font.size.large
                        width: parent.width - x
                        height: parent.height
                        iconSize: root.icon
                        round: true
                        mark: line.modelData.entry ? AppIcons.markFor(line.modelData.entry.id, "colour") : ""
                        result: line.modelData.entry?.name ?? ""
                        chosen: line.index === 1
                        legible: root.legible
                    }
                }
            }
        }

        Column {
            id: rail

            readonly property var keys: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".split("")

            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.large
            y: root.edge

            Repeater {
                model: rail.keys

                delegate: MiniText {
                    required property string modelData

                    height: (alphabet.height - root.edge * 2) / rail.keys.length
                    text: modelData
                    legible: root.legible
                    big: false
                    ink: Appearance.colour.textDim
                }
            }
        }
    }
}
