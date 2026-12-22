pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.services
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places
import "../../../../../services/quick-set.js" as Quick

Item {
    id: root

    property var row: Places.rowFor("quickHidden")

    readonly property string order: SettingsState.v("quickOrder")
    readonly property string hidden: SettingsState.v("quickHidden")
    readonly property var missing: QuickSet.missing
    readonly property bool changed: SettingsState.offersReset("quickOrder") || SettingsState.offersReset("quickHidden")

    property string held: ""
    property var wanted: null

    readonly property var orderKeys: root.wanted ?? root.order.split(" ")
    readonly property var hiddenKeys: root.hidden.split(" ")
    readonly property var shown: Quick.shown(root.orderKeys, root.hiddenKeys, root.missing)
    readonly property var on: root.shown.tiles.concat(root.shown.switches, root.shown.levels)
    readonly property var off: {
        const shelf = Quick.hiddenIn(root.orderKeys, root.hiddenKeys, root.missing);
        return shelf.tiles.concat(shelf.switches, shelf.levels).filter(key => !root.on.includes(key));
    }

    readonly property real gap: Appearance.padding.small
    readonly property real sectionGap: Appearance.padding.large
    readonly property var tall: ({
            tiles: 64,
            switches: 46,
            levels: 38
        })
    readonly property var columns: ({
            tiles: 2,
            switches: 2,
            levels: 1
        })
    readonly property var stack: {
        const names = SettingsState.v("quickSliders") === "top" ? ["levels", "tiles", "switches"] : ["tiles", "switches", "levels"];
        const made = Quick.stack(names.map(g => Quick.tall(root.shown[g].length, root.columns[g], root.tall[g], g === "switches" ? 0 : root.gap)), root.sectionGap);
        return {
            tops: Quick.each(g => made.tops[names.indexOf(g)]),
            total: made.total
        };
    }
    readonly property var slots: Quick.each(g => Quick.slots(root.shown[g], root.columns[g], root.width, root.tall[g], root.gap, g === "switches" ? 0 : root.gap))

    readonly property real shelfTop: root.stack.total + root.sectionGap * 2
    readonly property var chips: {
        const out = {};
        let x = 0;
        let y = root.shelfTop;
        for (const key of root.off) {
            const wide = Math.min(root.width - 44, root.needs[key] ?? 120);
            if (x > 0 && x + wide > root.width - (y === root.shelfTop ? 44 : 0)) {
                x = 0;
                y += 36 + root.gap;
            }
            out[key] = Qt.rect(x, y, wide, 36);
            x += wide + root.gap;
        }
        return out;
    }
    property var needs: ({})

    readonly property var icons: ({
            network: "wifi",
            bluetooth: "bluetooth",
            sound: "volume_up",
            power: "speed",
            quiet: "do_not_disturb_on",
            awake: "coffee",
            microphone: "mic",
            dark: "dark_mode",
            record: "screen_record",
            vpn: "vpn_lock",
            volume: "volume_up",
            brightness: "brightness_6",
            nightlight: "nightlight"
        })

    implicitHeight: height
    height: grow.value

    Follow {
        id: grow

        target: root.off.length ? (root.chips[root.off[root.off.length - 1]]?.y ?? root.shelfTop) + 36 : root.changed ? root.shelfTop + 36 : root.stack.total
        speed: Appearance.animation.revealSpeed
        startsAtTarget: true
    }

    function placeOf(key: string): rect {
        if (root.chips[key])
            return root.chips[key];
        const group = Quick.groupOf(key);
        const slot = root.slots[group][key];
        return slot ? Qt.rect(slot.x, root.stack.tops[group] + slot.y, slot.width, root.tall[group]) : Qt.rect(0, 0, 0, 0);
    }

    function flip(key: string): void {
        if (root.on.length === 1 && root.on[0] === key)
            SettingsState.refused("One control has to stay", "");
        else
            SettingsState.set("quickHidden", Quick.flip(root.hiddenKeys, key).join(" "));
    }

    function carry(key: string, x: real, y: real): void {
        const group = Quick.groupOf(key);
        const seen = root.shown[group];
        const at = Quick.near(seen, root.slots[group], root.tall[group], x, y - root.stack.tops[group]);
        root.held = key;
        root.wanted = Quick.moved(root.orderKeys, seen, key, at);
    }

    function drop(): void {
        const next = root.wanted;
        if (next)
            SettingsState.set("quickOrder", next.join(" "));
        root.wanted = null;
        root.held = "";
    }

    function nudge(key: string, steps: int): void {
        const seen = root.shown[Quick.groupOf(key)];
        SettingsState.set("quickOrder", Quick.moved(root.orderKeys, seen, key, seen.indexOf(key) + steps).join(" "));
    }

    function reset(): void {
        SettingsState.reset("quickOrder");
        SettingsState.reset("quickHidden");
    }

    function ask(item: Item, key: string, x: real, y: real): void {
        const seen = root.shown[Quick.groupOf(key)];
        const at = seen.indexOf(key);
        const actions = [{
                icon: at < 0 ? "add" : "remove",
                label: at < 0 ? "Show" : "Hide",
                run: () => root.flip(key)
            }];
        if (at > 0)
            actions.push({
                icon: "arrow_back",
                label: "Move earlier",
                run: () => root.nudge(key, -1)
            });
        if (at >= 0 && at < seen.length - 1)
            actions.push({
                icon: "arrow_forward",
                label: "Move later",
                run: () => root.nudge(key, 1)
            });
        if (root.changed)
            actions.push({
                icon: "restart_alt",
                label: "Reset to default",
                apart: true,
                run: () => root.reset()
            });
        SettingsView.askMenuAt(item, x, y, actions, -1);
    }

    Item {
        property var row: Places.rowFor("quickOrder")

        width: root.width
        height: root.stack.total
    }

    Repeater {
        model: Quick.KEYS

        delegate: BoardItem {
            id: control

            required property string modelData

            key: modelData
            icon: root.icons[modelData]
            label: Catalogue.CONTROL_NAMES[modelData]
            group: Quick.groupOf(modelData)
            shown: root.on.includes(modelData)
            visible: shown || root.off.includes(modelData)
            wide: group === "switches" && place.width === root.width
            place: root.placeOf(modelData)
            dragged: root.held === modelData

            onChipNeedChanged: control.tell()
            Component.onCompleted: control.tell()

            function tell(): void {
                const next = Object.assign({}, root.needs);
                next[control.modelData] = control.chipNeed;
                root.needs = next;
            }

            onPressed: root.flip(modelData)
            onCarried: (x, y) => root.carry(modelData, x, y)
            onDropped: root.drop()
            onNudged: steps => root.nudge(modelData, steps)
            onAsked: (x, y) => root.ask(control, modelData, x, y)
        }
    }

    SettingsTool {
        x: root.width - width
        y: root.shelfTop
        visible: root.changed
        icon: "restart_alt"
        tip: "Reset"
        onClicked: root.reset()
    }
}
