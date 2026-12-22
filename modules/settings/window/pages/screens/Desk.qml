import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property real shape: {
        const rects = SettingsState.liveRects.filter(r => !r.off && !r.mirror);
        if (!rects.length)
            return 1;
        const wide = Math.max(...rects.map(r => r.x + r.w)) - Math.min(...rects.map(r => r.x));
        const tall = Math.max(...rects.map(r => r.y + r.h)) - Math.min(...rects.map(r => r.y));
        return wide / Math.max(1, tall);
    }
    readonly property bool beside: root.width >= 700 && root.shape < 2
    readonly property real side: 236
    readonly property int columns: root.beside ? 1 : root.width >= 860 ? 4 : 2
    readonly property real cell: (knobs.width - (root.columns - 1) * knobs.spacing) / root.columns

    pad: 0

    Item {
        width: parent.width
        height: root.beside ? Math.max(360, knobs.height + 40) : canvas.height + knobs.height + 40

        PageSetting {
            Accessible.ignored: true
            anchors.fill: canvas
            around: 0
            headed: false
            row: canvas.row
        }

        ScreenCanvas {
            id: canvas

            property var row: Places.rowFor("scr:layout")

            width: root.beside ? parent.width - root.side - 40 : parent.width
            height: root.beside ? parent.height : Math.max(240, Math.min(420, (parent.width - 56) / root.shape + 144))
            editable: true
        }

        Rectangle {
            x: root.beside ? canvas.width : 0
            y: root.beside ? 0 : canvas.height
            width: root.beside ? 1 : parent.width
            height: root.beside ? parent.height : 1
            color: SettingsLook.line
        }

        Grid {
            id: knobs

            x: root.beside ? canvas.width + 20 : 20
            y: root.beside ? 20 : canvas.height + 20
            width: root.beside ? root.side : parent.width - 40
            columns: root.columns
            spacing: 18

            PickKnob {
                width: root.cell
                setting: "scr:res"
            }

            PickKnob {
                width: root.cell
                setting: "scr:hz"
            }

            ScaleKnob {
                width: root.cell
                setting: "scr:scale"
            }

            TurnKnob {
                width: root.cell
                setting: "scr:rot"
            }
        }
    }
}
