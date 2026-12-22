pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.modules.settings
import qs.modules.settings.window
import qs.modules.settings.window.pages.launcher
import qs.services
import "launcher/scenes.js" as Scenes
import "../../catalogue.js" as Catalogue
import "../../places.js" as Places

Column {
    id: root

    required property var place

    readonly property bool list: SettingsState.v("concept") === "list"
    readonly property var shownGroups: ["When nothing matches", "Quicklinks", "Snippets", "Aliases and hotkeys", "Clipboard", "AI"]

    function opened(): void {
        LauncherStage.follow();
        const group = root.shownGroups.find(title => SettingsView.sectionOpen(root.place.id, title));
        if (!group)
            return;
        SettingsView.setSection(root.place.id, group, false);
        Qt.callLater(root.settle, group);
    }

    function settle(group: string): void {
        if (Date.now() - (SettingsView.flash?.at ?? 0) > 300)
            SettingsView.point(root.place.sections.find(s => s.title === group).rows[0]);
    }

    function speak(): void {
        const last = SettingsState.changes[0];
        if (!SettingsView.live || !last || Date.now() - last.t > 1000)
            return;
        const words = root.list ? Scenes.liveWords(last.k) : "";
        if (words || hush.running)
            LivePreview.say(words);
        if (words)
            hush.restart();
        else
            hush.stop();
    }

    Component.onCompleted: {
        LauncherStage.pointed = "open";
        root.opened();
    }

    Component.onDestruction: if (hush.running)
        LivePreview.say("")

    Connections {
        target: SettingsView

        function onOpenSectionsChanged(): void {
            root.opened();
        }
    }

    Connections {
        target: SettingsState

        function onChangesChanged(): void {
            root.speak();
        }
    }

    Timer {
        id: hush

        interval: 5000
        onTriggered: LivePreview.say("")
    }

    component Area: PageGroup {
        id: area

        property string scene: ""

        width: root.width

        HoverHandler {
            onHoveredChanged: if (hovered)
                LauncherStage.pointed = area.scene
        }
    }

    component Fold: PageFold {
        width: root.width
        home: root.place
    }

    Area {
        scene: "open"

        StyleChoice {}

        Item {
            width: 1
            height: SettingsLook.gap - 4
        }

        PageRows {
            width: root.width
            refs: ["searchAt", "launcherW", "launcherIcon", "alphabetW", "alphabetIcon", "alphabetFavourites"]
        }
    }

    Area {
        scene: "open"
        title: root.list ? "Before you type" : "Favourites"

        PageRows {
            width: root.width
            visible: root.list
            joinedBelow: true
            refs: ["listPinned"]
        }

        PinnedApps {
            joinedTop: root.list
            joinedBottom: root.list
        }

        PageRows {
            width: root.width
            visible: root.list
            joinedAbove: true
            refs: ["listRecents"]
        }
    }

    Area {
        scene: "results"
        title: root.list ? "What it finds" : "What the list finds"

        SettingsSegments {
            Accessible.name: "Results from"
            width: root.width
            options: Scenes.TABS
            current: Scenes.TABS.indexOf(LauncherStage.tab)
            onPicked: i => LauncherStage.pick(Scenes.TABS[i])
        }

        Item {
            width: 1
            height: SettingsLook.gap - 4
        }

        SwitchGrid {
            rows: Scenes.kindsIn(LauncherStage.tabRows)
            faces: Scenes.KINDS
            columns: root.width >= 540 ? 2 : 1
            joinedBelow: true
        }

        SettingsRows {
            width: root.width
            joinedAbove: true
            rows: Scenes.rest(LauncherStage.tabRows)
        }
    }

    Area {
        scene: "nothing"
        title: root.list ? "When nothing matches" : "When the list finds nothing"

        SwitchGrid {
            rows: ["fallbackWeb", "fallbackYoutube", "fallbackWikipedia", "fallbackMaps", "fallbackTerminal"].map(Places.rowFor)
            faces: Scenes.FALLBACKS
            columns: root.width >= 540 ? 5 : 3
            plated: true
            joinedBelow: true
        }

        PageRows {
            width: root.width
            joinedAbove: true
            refs: ["webSearch"]
        }
    }

    Area {
        scene: "results"
        title: "Quicklinks"

        PageRows {
            width: root.width
            refs: ["w:quicklinks:0"]
        }
    }

    Area {
        scene: "results"
        title: "Snippets"

        PageRows {
            width: root.width
            refs: ["w:snippets:0"]
        }
    }

    Area {
        scene: "results"
        title: "Aliases and hotkeys"

        PageRows {
            width: root.width
            refs: ["w:shortcuts:0", "w:shortcuts:1"]
        }
    }

    Area {
        scene: "clipboard"
        title: "Clipboard"

        PageRows {
            width: root.width
            joinedBelow: true
            refs: ["clip", "clipDays", "clipEnter"]
        }

        SkippedApps {
            joinedTop: true
        }
    }

    Area {
        scene: "ask"
        title: "AI"

        PageRows {
            width: root.width
            joinedBelow: true
            refs: ["aiOn"]
        }

        AiServices {
            joinedTop: true
            joinedBottom: true
        }

        PageRows {
            readonly property string backend: SettingsState.v("aiBackend")
            readonly property var fitting: ["aiModel"].concat(["claude", "codex"].includes(backend) ? ["aiWeb", "act:aiAccount"] : backend === "openai" ? ["aiKey", "aiAddress"] : ["aiOllama"], ["act:aiCheck"])
            readonly property string asked: SettingsView.flash?.uid ?? ""

            width: root.width
            joinedAbove: true
            refs: ["aiModel", "aiWeb", "act:aiAccount", "aiKey", "aiAddress", "aiOllama", "act:aiCheck"].filter(ref => fitting.includes(ref) || Places.rowFor(ref).uid === asked)
        }
    }

    Item {
        width: 1
        height: Appearance.padding.normal
    }

    Fold {
        named: "Opening"
    }

    Fold {
        named: "Hidden apps, folders and icons"
    }

    Fold {
        named: "Answers"
    }

    Fold {
        named: "Notes"
    }

    Fold {
        named: "Focus timer"
    }

    Fold {
        named: "Clipboard limits"
    }

    Fold {
        named: "Plugins"
    }
}
