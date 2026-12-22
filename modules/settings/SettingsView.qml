pragma Singleton

import QtQuick
import Quickshell
import qs.config
import qs.services
import "catalogue.js" as Catalogue
import "places.js" as Places

Singleton {
    id: root

    property string current: "home"

    readonly property var place: Places.PLACE_BY_ID[root.current] ?? null
    readonly property bool home: !root.place
    readonly property bool part: root.place?.part ?? false
    readonly property string title: root.place?.name ?? ""

    property string lifted: ""
    property var pin: null

    property bool compact: false
    property bool tiny: false

    property string query: ""

    property bool live: false
    readonly property string liveOn: root.live && root.part && Settings.open ? root.current : ""

    onLiveOnChanged: root.showLive()

    function showLive(): void {
        if (Host.guest && Host.shell)
            LivePreview.show(root.liveOn, Settings.screenName);
    }

    Connections {
        target: Config

        function onUnsavedChanged(): void {
            if (root.liveOn && Host.shell && Config.unsaved.length)
                LivePreview.tune(Config.untold());
        }
    }

    Connections {
        target: Host

        function onAttachedToChanged(): void {
            if (root.liveOn)
                root.showLive();
        }
    }

    property string layoutHover: ""
    property var drawing: null

    property var flash: null

    readonly property bool reduceMotion: SettingsState.v("reduceMotion")

    property var openSections: ({})
    property var openRows: ({})

    function takeReveal(): void {
        if (!Settings.reveal)
            return;
        root.go(Settings.reveal);
        Settings.reveal = "";
    }

    Component.onCompleted: {
        if (Settings.page && Settings.page !== root.current)
            root.go(Settings.page);
        Qt.callLater(root.takeReveal);
    }

    function go(name: string): void {
        const to = Places.resolve(name) ?? Places.resolve("home");
        if (to.place !== root.current) {
            root.current = to.place;
            root.pin = null;
        }
        Settings.page = root.current;
        if (to.section)
            root.setSection(to.place, to.section, true);
        if (to.row)
            root.point(to.row);
    }

    function openRow(row: var): void {
        const at = Places.homeOf(row);
        if (!at)
            return;
        root.go(at.place.id);
        if (at.section)
            root.setSection(at.place.id, at.section.title, true);
        root.point(row);
    }

    function point(row: var): void {
        for (let r = row; r.parent; r = r.parent)
            root.setOpen(r.parent.uid, true);
        root.flash = {
            uid: row.uid,
            at: Date.now()
        };
    }

    function sectionOpen(place: string, title: string): bool {
        return !!root.openSections[`${place}/${title}`];
    }

    function setSection(place: string, title: string, open: bool): void {
        const next = Object.assign({}, root.openSections);
        if (open)
            next[`${place}/${title}`] = true;
        else
            delete next[`${place}/${title}`];
        root.openSections = next;
    }

    function lift(uid: string, on: bool): void {
        if (on)
            root.lifted = uid;
        else if (root.lifted === uid)
            root.lifted = "";
    }

    function isOpen(uid: string): bool {
        return !!root.openRows[uid];
    }

    function setOpen(uid: string, open: bool): void {
        const next = Object.assign({}, root.openRows);
        if (open)
            next[uid] = true;
        else
            delete next[uid];
        root.openRows = next;
    }

    signal menuAsked(Item host, real x, real y, var actions, int worn)

    function askMenu(host: Item, actions: var, worn: int): void {
        root.menuAsked(host, host.width, 0, actions, worn);
    }

    function askMenuAt(host: Item, x: real, y: real, actions: var, worn: int): void {
        root.menuAsked(host, x, y, actions, worn);
    }

    function openPin(type: string, id: var, title: string): void {
        root.pin = {
            type,
            id,
            title: title ?? ""
        };
    }

    function pinTitle(p: var): string {
        if (!p)
            return "";
        switch (p.type) {
        case "net":
            return p.id || p.title;
        case "scan":
            return "Scan a code";
        case "dev":
            return Bluetooth.deviceAt(p.id)?.name ?? "Device";
        case "key":
            return Catalogue.sentence(p.title || "Key");
        case "restore":
            return "Restore settings";
        case "workshop":
            return "Layout workshop";
        }
        return "";
    }

    function unpin(): void {
        root.pin = null;
    }

    property var toast: null
    property int toastSerial: 0

    function drop(text: string, icon: string, action: var): void {
        if (icon === "error")
            Notify.alert("error");
        root.toast = {
            text,
            icon: icon || "check",
            action: action ?? null,
            serial: ++root.toastSerial
        };
    }

    function clearToast(): void {
        root.toast = null;
    }

    Connections {
        target: SettingsState

        function onRefused(why: string, go: string): void {
            root.drop(why, "edit_off", go ? {
                label: "go there",
                run: () => root.go(go)
            } : null);
        }
    }

    Connections {
        target: Settings

        function onScreenNameChanged(): void {
            if (root.liveOn)
                root.showLive();
        }

        function onPageChanged(): void {
            if (Settings.page && Settings.page !== root.current)
                root.go(Settings.page);
        }

        function onRevealChanged(): void {
            root.takeReveal();
        }
    }
}
