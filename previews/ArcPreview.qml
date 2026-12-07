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

        function at(phi: real, r: real): point {
            const d = Geo.along(phi, -1);
            return Qt.point(arc.width + d.x * r, arc.originY + d.y * r);
        }

        function sliceAt(i: int): point {
            const s = arc.slices[i];
            return win.at(s.mid, (arc.hole + arc.ring) / 2);
        }

        property int stepIndex: 0

        readonly property var steps: [() => arc.openAt(arc.height / 2), () => {
                const p = win.sliceAt(0);
                arc.track(p.x, p.y);
            }, () => {
                const p = win.sliceAt(0);
                arc.press(p.x, p.y, false);
                arc.holdAt = Date.now() - 360;
            }, () => {
                arc.pressing = false;
                arc.gesture = "";
                arc.holdProgress = 0;
                const b = arc.bandArcs[arc.bandArcs.length - 1];
                const p = win.at(Geo.valueAngle(0.35, b), arc.bandInner + arc.bandWidth / 2);
                arc.press(p.x, p.y, false);
            }]

        readonly property var names: ["open", "hover", "hold", "band"]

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
