pragma Singleton

import QtQuick
import Quickshell
import "redraws.js" as Redraws

Singleton {
    id: root

    property bool hitboxes: false
    property bool redraws: false
    readonly property bool changes: Quickshell.env("QSG_VISUALIZE") === "changes"

    property var meters: []
    property var rows: []

    function join(meter: var): void {
        root.meters = root.meters.concat([meter]);
    }

    function part(meter: var): void {
        root.meters = root.meters.filter(m => m !== meter);
    }

    function turn(view: string, how: string): string {
        if (view !== "hitboxes" && view !== "redraws")
            return `refused: no view ${view}`;
        const now = root[view];
        const next = how === "on" ? true : how === "off" ? false : how === "toggle" || how === "" ? !now : null;
        if (next === null)
            return `refused: ${view} takes on, off or toggle`;
        root[view] = next;
        return `${view} ${next ? "on" : "off"}`;
    }

    function status(): string {
        return [`hitboxes ${root.hitboxes ? "on" : "off"}`, `redraws  ${root.redraws ? "on" : "off"}`, `changes  ${root.changes ? "on" : "off"}`].concat(root.redraws ? root.rows.map(r => `  ${r.key} ${r.rate}/s worst ${r.worst} ms slow ${r.slow}`) : []).join("\n");
    }

    onRedrawsChanged: {
        root.meters.forEach(m => m.take());
        root.rows = [];
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.redraws
        onTriggered: root.rows = Redraws.tally(root.rows, root.meters.map(m => m.take()), 20)
    }
}
