import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.modules.arc
import "../modules/arc/arc-geometry.js" as Geo

ShellRoot {
    PanelWindow {
        id: win

        anchors.left: true
        anchors.right: true
        anchors.top: true
        anchors.bottom: true

        color: "black"
        exclusiveZone: 0
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "banditshell-arcpreview"

        readonly property string shots: Quickshell.env("BANDITSHELL_SHOTS") ?? ""
        readonly property string wall: win.shots ? `${win.shots}/wall.jpg` : ""

        Item {
            id: desk

            anchors.fill: parent

            Image {
                anchors.fill: parent
                source: win.wall ? `file://${win.wall}` : ""
                fillMode: Image.PreserveAspectCrop
            }

            GlassSource {
                id: backdrop

                anchors.fill: parent
                source: win.wall
                Component.onCompleted: Backdrops.offer(win, backdrop)
            }

            Arc {
                id: arc

                anchors.fill: parent
                border: Appearance.sizes.border
            }
        }

        function place(phi: real, r: real): point {
            const d = Geo.along(phi, -1);
            return Qt.point(arc.width + d.x * r, arc.originY + d.y * r);
        }

        function go(level: int, key: string, radius: real): void {
            const list = arc.itemsOf(level);
            const i = Math.max(0, list.findIndex(item => item.key === key));
            const p = win.place(arc.slicesOf(level)[i].mid, radius);
            arc.track(p.x, p.y);
        }

        property int stepIndex: 0

        readonly property string first: Quickshell.env("ARC_RING") || "sound"
        readonly property string second: Quickshell.env("ARC_SUBRING") || "sound.outputs"

        readonly property var steps: [() => arc.openAt(arc.height / 2), () => win.go(0, win.first, (arc.hole + arc.ring) / 2), () => {
                win.go(0, win.first, arc.bandReach + 10);
            }, () => {
                const b = arc.boundsOf(1);
                win.go(1, win.second, (b.inner + b.outer) / 2);
                win.go(1, win.second, b.outer + 20);
            }, () => {
                const b = arc.boundsOf(2);
                win.go(2, arc.itemsOf(2)[0]?.key ?? "", (b.inner + b.outer) / 2);
            }, () => {
                arc.track(arc.width - 10, arc.originY);
                const band = arc.bandArcs[arc.levels.findIndex(level => level.key === "warmth")];
                const p = win.place(Geo.valueAngle(0.35, band), arc.bandInner + arc.bandWidth / 2);
                arc.press(p.x, p.y, false);
            }]

        readonly property var names: ["open", "hover", "ring", "deeper", "deepest", "band"]

        Timer {
            interval: 1200
            running: true
            repeat: true
            onTriggered: {
                if (win.stepIndex > 0)
                    desk.grabToImage(r => r.saveToFile(`${win.shots}/arc-${win.names[win.stepIndex - 1]}.png`));
                if (win.stepIndex >= win.steps.length) {
                    console.log("DONE");
                    Qt.callLater(Qt.quit);
                    return;
                }
                win.steps[win.stepIndex]();
                win.stepIndex++;
            }
        }
    }
}
