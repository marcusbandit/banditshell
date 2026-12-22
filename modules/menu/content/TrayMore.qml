pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property var items: []

    property var picked: null

    readonly property bool open: !!root.picked && root.items.includes(root.picked)

    readonly property real listWidth: {
        let widest = 0;
        for (let i = 0; i < apps.count; i++)
            widest = Math.max(widest, apps.itemAt(i)?.naturalWidth ?? 0);
        return widest;
    }

    readonly property real menuWidthHint: root.open ? Math.max(back.naturalWidth, sheet.menuWidthHint) : root.listWidth

    implicitHeight: root.open ? menu.implicitHeight : list.implicitHeight

    onOpenChanged: {
        arrive.value = 0;
        arrive.target = 1;
    }

    function choose(item: var): void {
        if (Tray.hasMenu(item) || !Tray.activate(item))
            root.picked = item;
        else
            root.QsWindow.window?.menus?.hide();
    }

    Follow {
        id: arrive

        target: 1
        value: 1
        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
    }

    Column {
        id: list

        width: root.width
        visible: !root.open
        opacity: arrive.value
        spacing: Appearance.stroke.line

        Repeater {
            id: apps

            model: ScriptModel {
                values: root.items
            }

            delegate: TrayRow {
                id: app

                required property var modelData
                required property int index

                width: root.width
                label: Tray.nameOf(app.modelData)
                opens: app.index === 0
                closes: app.index === root.items.length - 1

                mark: Component {
                    AppMark {
                        spec: Tray.markFor(app.modelData)
                        fits: AppIcons.fits
                        onMeasured: (path, box) => AppIcons.recordFit(path, box)
                    }
                }

                onActivated: root.choose(app.modelData)
            }
        }
    }

    Column {
        id: menu

        width: root.width
        visible: root.open
        opacity: arrive.value
        spacing: Appearance.padding.small

        TrayRow {
            id: back

            width: root.width
            icon: "arrow_back"
            label: "All tray icons"
            onActivated: root.picked = null
        }

        TrayMenu {
            id: sheet

            width: root.width
            item: root.open ? root.picked : null
        }
    }
}
