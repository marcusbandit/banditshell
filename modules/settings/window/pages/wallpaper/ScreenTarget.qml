pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../places.js" as Places

Row {
    id: root

    property var row: Places.rowFor("wallTarget")

    readonly property var choices: [["this screen", "This screen"], ["everywhere", "All screens"]]
    readonly property rect all: {
        let left = Infinity;
        let top = Infinity;
        let right = -Infinity;
        let bottom = -Infinity;
        for (const s of Quickshell.screens) {
            left = Math.min(left, s.x);
            top = Math.min(top, s.y);
            right = Math.max(right, s.x + s.width);
            bottom = Math.max(bottom, s.y + s.height);
        }
        return Qt.rect(left, top, Math.max(1, right - left), Math.max(1, bottom - top));
    }

    visible: SettingsState.screenCount > 1
    spacing: SettingsLook.gap

    Repeater {
        model: root.visible ? root.choices : []

        delegate: PickCard {
            id: card

            required property var modelData

            readonly property bool every: card.modelData[0] === "everywhere"

            width: (root.width - root.spacing) / 2
            drawn: 96
            label: card.modelData[1]
            on: SettingsState.v("wallTarget") === card.modelData[0]
            onPicked: SettingsState.set("wallTarget", card.modelData[0])

            Item {
                id: desk

                readonly property real zoom: Math.min(parent.width / root.all.width, parent.height / root.all.height) * 0.86

                anchors.centerIn: parent
                width: root.all.width * desk.zoom
                height: root.all.height * desk.zoom

                Repeater {
                    model: Quickshell.screens

                    delegate: SquircleRect {
                        id: monitor

                        required property var modelData

                        readonly property bool aimed: card.every || monitor.modelData.name === Settings.screenName

                        x: (monitor.modelData.x - root.all.x) * desk.zoom + 2
                        y: (monitor.modelData.y - root.all.y) * desk.zoom + 2
                        width: monitor.modelData.width * desk.zoom - 4
                        height: monitor.modelData.height * desk.zoom - 4
                        radius: 6
                        color: Qt.alpha(card.ink, 0.12)
                        stroke: Qt.alpha(card.ink, monitor.aimed ? 1 : 0.3)
                        strokeWidth: 2

                        SquircleImage {
                            anchors.fill: parent
                            anchors.margins: 4
                            visible: monitor.aimed
                            radius: 3
                            source: Wallpaper.faceOf(Wallpaper.currentOn(Settings.screenName))
                        }
                    }
                }
            }
        }
    }
}
