pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.controls
import qs.services

FloatingWindow {
    id: win

    title: Diablo.windowTitle
    color: Appearance.colour.surfaceSolid
    implicitWidth: Appearance.sizes.launcherWidth
    implicitHeight: Math.round(Appearance.sizes.launcherWidth * 1.2)

    onVisibleChanged: if (!win.visible)
        Qt.callLater(Diablo.hideWindow)

    Item {
        id: body

        anchors.fill: parent
        focus: true

        readonly property bool active: body.Window.active

        onActiveChanged: Diablo.windowActive = body.active
        Component.onDestruction: Diablo.windowActive = false

        Keys.onPressed: event => {
            if (!sheet.open)
                return;
            sheet.key(event);
            event.accepted = true;
        }

        DiabloPage {
            id: page

            anchors.fill: parent
            anchors.margins: Appearance.padding.large
            detached: true

            Component.onCompleted: Qt.callLater(page.takeFocus)
            onBack: Diablo.hideWindow()
            onAsks: (item, actions, x, y) => {
                const at = item.mapToItem(sheet, x, y);
                sheet.popup(at.x, at.y, actions);
            }
        }

        ActionSheet {
            id: sheet

            anchors.fill: parent
            z: 10
            onClosed: page.takeFocus()
        }
    }
}
