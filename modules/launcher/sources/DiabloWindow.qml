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
    implicitWidth: Math.round(Appearance.sizes.launcherWidth * 1.5)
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

            anchors.left: parent.left
            anchors.right: side.visible && !side.over ? side.left : parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.margins: Appearance.padding.large
            detached: true

            Component.onCompleted: Qt.callLater(page.takeFocus)
            onBack: Diablo.hideWindow()
            onAsks: (item, actions, x, y) => {
                const at = item.mapToItem(sheet, x, y);
                sheet.popup(at.x, at.y, actions);
            }
        }

        Rectangle {
            id: side

            readonly property real wish: Math.round(Appearance.sizes.launcherWidth * 0.55)
            readonly property bool over: body.width < Appearance.sizes.launcherWidth * 0.75 + side.wish

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: side.over ? Math.min(body.width, side.wish) : side.wish
            visible: Diablo.sidebar
            color: win.color

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                width: Appearance.stroke.line
                height: parent.height
                color: Appearance.colour.separator
            }

            DiabloUsage {
                anchors.fill: parent
                anchors.margins: Appearance.padding.large
                anchors.rightMargin: Appearance.padding.small
                onClosed: {
                    Diablo.sidebar = false;
                    page.takeFocus();
                }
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
