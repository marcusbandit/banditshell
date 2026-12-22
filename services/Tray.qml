pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.config

Singleton {
    id: root

    property var brief: Host.sharing ? root.items.map(item => ({
                id: item.id ?? "",
                title: item.title ?? "",
                tooltipTitle: item.tooltipTitle ?? "",
                icon: String(item.icon ?? "").startsWith("image://icon/") ? String(item.icon) : ""
            })) : []

    readonly property var items: Host.guest ? root.brief : [...SystemTray.items.values].filter(i => i && i.status !== Status.Passive).sort((a, b) => root.idOf(a).localeCompare(root.idOf(b)) || root.keyOf(a).localeCompare(root.keyOf(b)))

    SharedService {
        id: link

        name: "tray"
        owner: root
        keys: ["brief"]
    }

    function idOf(item: var): string {
        return item?.id || item?.title || "";
    }

    function keyOf(item: var): string {
        const address = String(item).match(/\(0x([0-9a-f]+)/)?.[1] ?? "";
        return `${root.idOf(item)}@${address}`;
    }

    function nameOf(item: var): string {
        return item?.title || item?.tooltipTitle || item?.id || "tray item";
    }

    function tipOf(item: var): string {
        return [root.nameOf(item), root.detailOf(item)].filter(p => p).join(" · ");
    }

    function detailOf(item: var): string {
        const name = root.nameOf(item);
        return [item?.tooltipTitle ?? "", item?.tooltipDescription ?? ""].filter(p => p && p !== name).join(" · ");
    }

    function classFor(id: string): string {
        if (!id)
            return "";
        const want = id.toLowerCase();
        for (const cls of AppIcons.classes) {
            const low = cls.toLowerCase();
            if (low === want || low.split(".").pop() === want)
                return cls;
        }
        return "";
    }

    function markFor(item: var): string {
        const id = item?.id ?? "";
        if (!id)
            return root.artFor(item?.icon ?? "");
        const cls = root.classFor(id);
        const picked = AppIcons.markFor(id) || AppIcons.markFor(id.toLowerCase()) || (cls ? AppIcons.markFor(cls) : "");
        if (picked)
            return picked;
        return root.artFor(item?.icon ?? "");
    }

    function artFor(art: string): string {
        if (!art)
            return "";
        const drawnByApp = !art.startsWith("image://icon/");
        const colourful = Config.values.sidebar.workspaces.iconMode === "colour";
        return `${drawnByApp && colourful ? "image" : "mono"}:${art}`;
    }

    function urgent(item: var): bool {
        return item?.status === Status.NeedsAttention;
    }

    function hasMenu(item: var): bool {
        return !!item && (item.hasMenu || item.onlyMenu);
    }

    function activate(item: var): bool {
        if (!item || item.onlyMenu)
            return false;
        item.activate();
        return true;
    }

    function secondary(item: var): void {
        item?.secondaryActivate();
    }

    function scroll(item: var, delta: int): void {
        item?.scroll(delta, false);
    }
}
