pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue

PagePane {
    id: root

    property string key: ""

    readonly property real tile: 56
    readonly property var options: Catalogue.options(control.row, SettingsState)
    readonly property int fits: Math.max(2, Math.floor((root.width - root.pad * 2 + SettingsLook.gap) / (root.tile + SettingsLook.gap)))
    readonly property int chosen: root.options.findIndex(o => Catalogue.same(o[0], control.value))
    readonly property bool spills: root.options.length > root.fits
    readonly property var shown: {
        if (!root.spills)
            return root.options;
        const some = root.options.slice(0, root.fits - 1);
        if (root.chosen >= some.length)
            some[some.length - 1] = root.options[root.chosen];
        return some;
    }
    readonly property string stray: SettingsState.defaultNote(root.key)

    PageControl {
        id: control

        key: root.key
        gap: 12

        Row {
            id: line

            spacing: SettingsLook.gap

            Repeater {
                model: root.shown

                delegate: Item {
                    id: app

                    required property var modelData

                    readonly property bool on: Catalogue.same(app.modelData[0], control.value)
                    readonly property bool keyable: true

                    function press(): void {
                        if (!app.on)
                            control.set(app.modelData[0]);
                    }

                    Accessible.role: Accessible.RadioButton
                    Accessible.name: String(app.modelData[1])
                    Accessible.checkable: true
                    Accessible.checked: app.on
                    Accessible.onPressAction: app.press()

                    width: root.tile
                    height: root.tile

                    FocusMark {
                        shown: app.activeFocus
                    }

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.normal
                        color: app.on ? Appearance.colour.chosen : hand.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
                        rim: app.on ? 0 : 0.7
                    }

                    AppMark {
                        anchors.centerIn: parent
                        spec: DesktopIndex.markFor(app.modelData[0])
                        fallback: control.row.icon
                        size: 32
                        color: app.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
                    }

                    MouseArea {
                        id: hand

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: app.press()
                    }

                    HoverTip {
                        host: app
                        text: String(app.modelData[1])
                        asked: hand.containsMouse && !app.on
                    }
                }
            }

            Item {
                id: rest

                readonly property bool keyable: root.spills

                function press(): void {
                    SettingsView.askMenu(rest, root.options.map(o => ({
                                icon: "radio_button_unchecked",
                                label: String(o[1]),
                                run: () => control.set(o[0])
                            })), root.chosen);
                }

                Accessible.role: Accessible.Button
                Accessible.name: `${control.label}, all apps`
                Accessible.onPressAction: rest.press()

                visible: root.spills
                width: root.tile
                height: root.tile

                FocusMark {
                    shown: rest.activeFocus
                }

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal
                    color: more.containsMouse ? Appearance.colour.fillStrong : "transparent"
                }

                Icon {
                    anchors.centerIn: parent
                    name: "more_horiz"
                    color: Appearance.colour.textDim
                }

                MouseArea {
                    id: more

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: rest.press()
                }
            }
        }

        StyledText {
            y: visible && root.options.length ? root.tile + 12 : 0
            width: control.width
            visible: text !== ""
            text: root.options.length ? root.stray : "None installed"
            height: visible ? implicitHeight : 0
            elide: Text.ElideRight
            color: Appearance.colour.textDim
        }
    }
}
