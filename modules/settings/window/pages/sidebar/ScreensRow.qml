pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue

DrawnRow {
    id: root

    readonly property var own: Catalogue.screensWritten(SettingsState.v("barScreens"))

    key: "barScreens"
    visible: Catalogue.present(root.row, SettingsState)
    height: visible ? implicitHeight : 0

    function flip(name: string): void {
        const next = Object.assign({}, root.own);
        if (next[name] === false)
            delete next[name];
        else
            next[name] = false;
        SettingsState.set("barScreens", Catalogue.screensRead(next));
    }

    below: Row {
        id: line

        readonly property real tall: 84
        readonly property real need: Quickshell.screens.reduce((sum, s) => sum + s.width / s.height * line.tall, 0) + spacing * (Quickshell.screens.length - 1)
        readonly property real fit: Math.min(1, width / Math.max(1, line.need))

        height: line.tall * line.fit + 26
        spacing: Appearance.padding.normal

        Repeater {
            model: Quickshell.screens

            delegate: Item {
                id: screen

                required property var modelData

                readonly property bool on: root.own[screen.modelData.name] !== false
                readonly property bool keyable: root.enabled && !root.off

                function press(): void {
                    root.flip(screen.modelData.name);
                }

                Accessible.role: Accessible.CheckBox
                Accessible.name: screen.modelData.name
                Accessible.checkable: true
                Accessible.checked: screen.on
                Accessible.onPressAction: screen.press()

                width: screen.modelData.width / screen.modelData.height * line.tall * line.fit
                height: line.height

                SquircleRect {
                    id: glass

                    width: parent.width
                    height: line.tall * line.fit
                    radius: 10
                    color: pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                    stroke: SettingsLook.line
                    strokeWidth: 1

                    SquircleRect {
                        width: 12 * shows.value
                        height: parent.height
                        radius: 0
                        topLeftRadius: 10
                        bottomLeftRadius: 10
                        color: Appearance.colour.chosen
                    }

                    Follow {
                        id: shows

                        target: screen.on ? 1 : 0
                        speed: Appearance.animation.revealSpeed
                        epsilon: 0.004
                        startsAtTarget: true
                    }
                }

                FocusMark {
                    id: ring

                    anchors.fill: glass
                    anchors.margins: -ring.reach
                    shown: screen.activeFocus
                    radius: 10 + ring.reach
                }

                StyledText {
                    Accessible.ignored: true
                    anchors.bottom: parent.bottom
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: screen.modelData.name
                    font.pixelSize: Appearance.font.size.small
                    color: screen.on ? Appearance.colour.text : Appearance.colour.textFaint
                }

                MouseArea {
                    id: pointer

                    Accessible.ignored: true
                    anchors.fill: parent
                    enabled: !root.off
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: screen.press()
                }
            }
        }
    }
}
