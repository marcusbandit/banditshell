import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../../../components/squircle.js" as Squircle

Item {
    id: root

    property string screen: ""
    property string lit: ""
    property string subject: ""
    property bool pickable: true
    property bool unfolded: false

    signal pointed(string part)
    signal unpointed(string part)
    signal picked(string part)

    readonly property bool bare: Appearance.bare
    readonly property real inset: root.bare ? 0 : Appearance.sizes.border
    readonly property real railEdge: root.bare ? 0 : SettingsState.v("sidebar") ? sidebar.width : root.inset
    readonly property var apps: {
        const open = [];
        for (const w of Object.values(Hypr.clients).reduce((all, list) => all.concat(list), [])) {
            const entry = Apps.entryFor(Hypr.classOf(w));
            if (entry && !open.includes(entry))
                open.push(entry);
        }
        return open.concat(Apps.pinned(6).filter(e => !open.includes(e))).slice(0, 6);
    }
    readonly property var boxes: ({
            sidebar,
            launcher,
            notifications,
            widgets,
            windows,
            arc,
            wallpaper
        })

    function boxOf(part: string): rect {
        const item = root.boxes[part];
        return item ? Qt.rect(item.x, item.y, item.width, item.height) : Qt.rect(0, 0, root.width, root.height);
    }

    function sight(part: string, eye: string): rect {
        const w = root.width;
        const h = root.height;
        const box = root.boxOf(part);
        const around = pad => Qt.rect(box.x - pad, box.y - pad, box.width + pad * 2, box.height + pad * 2);
        switch (part) {
        case "sidebar":
            return eye === "rail middle" ? Qt.rect(0, h * 0.3, 340, h * 0.4) : eye === "rail bottom" ? Qt.rect(0, h * 0.62, 340, h * 0.38) : eye === "rail clock" ? (Config.values.sidebar.glance === "rail top" ? Qt.rect(0, 0, 340, h * 0.38) : Qt.rect(0, h * 0.62, 340, h * 0.38)) : Qt.rect(0, h * 0.5, 440, h * 0.5);
        case "windows":
            return eye === "window corner" ? Qt.rect(0, 0, 400, 330) : around(60);
        case "launcher":
            return Qt.rect(box.x - 60, root.inset, box.width + 120, h - root.inset * 2);
        case "notifications":
            return SettingsState.v("notifPlace") === "island" ? Qt.rect(box.x - 150, 0, box.width + 300, 360) : Qt.rect(w - 760, 0, 760, 420);
        case "widgets":
            return Qt.rect(w - 460, 0, 460, h);
        case "arc":
            return Qt.rect(w - 560, h * 0.08, 560, h * 0.84);
        }
        return Qt.rect(0, 0, w, h);
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colour.pane
    }

    StagePart {
        id: wallpaper

        part: "wallpaper"
        stage: root
        anchors.fill: parent

        SquircleImage {
            anchors.fill: parent
            visible: SettingsState.v("wallOn")
            radius: 0
            decodeWidth: Math.max(1600, root.width)
            decodeHeight: decodeWidth * root.height / Math.max(1, root.width)
            source: Wallpaper.faceOf(Wallpaper.currentOn(root.screen))
            focusPoint: Wallpaper.focusOn(root.screen, Wallpaper.currentOn(root.screen))
        }
    }

    StageWindows {
        id: windows

        stage: root
        presence: ["wallpaper", "launcher", "notifications"].indexOf(root.subject) < 0 ? 1 : 0
    }

    StageWidgets {
        id: widgets

        stage: root
    }

    Shape {
        anchors.fill: parent
        visible: !root.bare
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Appearance.colour.surface
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: {
                    const r = Appearance.rounding.base;
                    const w = root.width - root.railEdge - root.inset;
                    const h = root.height - root.inset * 2;
                    return `M 0 0 H ${root.width} V ${root.height} H 0 Z ${Squircle.outline(w, h, r, r, r, r, Appearance.rounding.power, root.railEdge, root.inset)}`;
                }
            }
        }

        ShapePath {
            fillColor: Appearance.sizes.roundOuter ? Appearance.colour.frame : "transparent"
            strokeColor: "transparent"
            fillRule: ShapePath.OddEvenFill

            PathSvg {
                path: {
                    const r = Appearance.sizes.windowRadius;
                    return `M 0 0 H ${root.width} V ${root.height} H 0 Z ${Squircle.outline(root.width, root.height, r, r, r, r, Appearance.rounding.power)}`;
                }
            }
        }
    }

    StageSidebar {
        id: sidebar

        stage: root
        height: root.height
        unfolded: root.unfolded
        visible: !root.bare
    }

    StageNotification {
        id: notifications

        stage: root
        presence: root.subject === "" || root.subject === "notifications" ? resting : 0
    }

    StageLauncher {
        id: launcher

        stage: root
        presence: root.subject === "" || root.subject === "launcher" ? 1 : 0
    }

    StageArc {
        id: arc

        stage: root
        out: root.lit === "arc" || root.subject === "arc"
    }
}
