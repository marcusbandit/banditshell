pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.widgets
import "../ask.js" as Ask
import "../catalogue.js" as Catalogue

Item {
    id: root

    property real tallest: 600
    property int current: 0

    readonly property string text: SettingsView.query.trim()
    readonly property bool open: root.text !== ""
    property var hits: []
    readonly property var found: root.open ? Ask.search(root.text, 5, r => Catalogue.present(r, SettingsState) && Catalogue.present(r.group, SettingsState)) : []
    readonly property bool asks: SettingsAsk.available
    readonly property int count: root.hits.length + (root.asks ? 1 : 0)
    readonly property string part: {
        const place = root.hits[Math.min(root.current, root.hits.length - 1)]?.place;
        return place?.part ? place.id : "";
    }

    onTextChanged: root.current = 0
    onFoundChanged: if (root.found.length !== root.hits.length || root.found.some((hit, i) => hit.row !== root.hits[i].row))
        root.hits = root.found

    function step(by: int): void {
        root.current = Math.max(0, Math.min(root.count - 1, root.current + by));
    }

    function accept(): void {
        if (root.current < root.hits.length)
            root.openHit(root.hits[root.current].row);
        else if (root.asks && root.text)
            SettingsAsk.ask(root.text);
    }

    function openHit(row: var): void {
        SettingsView.query = "";
        SettingsView.openRow(row);
    }

    implicitHeight: Math.min(root.tallest, body.implicitHeight + 16)
    visible: root.open && root.count > 0

    DropShadow {
        anchors.fill: plate
        radius: plate.radius
    }

    SquircleRect {
        id: plate

        anchors.fill: parent
        radius: Appearance.rounding.large
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.1)
    }

    MouseArea {
        anchors.fill: parent
        onWheel: wheel => wheel.accepted = true
    }

    Flickable {
        id: scroll

        anchors.fill: parent
        anchors.margins: 8
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        WheelStep {
            flick: scroll
        }

        Column {
            id: body

            width: scroll.width
            spacing: 2

            Repeater {
                id: list

                model: root.hits

                delegate: Item {
                    id: hit

                    required property var modelData
                    required property int index

                    readonly property bool widget: ["fact", "board"].includes(hit.modelData.row.kind) || hit.modelData.row.kind === "w" && hit.modelData.row.w !== "volume"

                    width: body.width
                    height: cell.height

                    HoverHandler {
                        onHoveredChanged: if (hovered)
                            root.current = hit.index
                    }

                    Loader {
                        id: cell

                        width: parent.width
                        sourceComponent: hit.widget ? link : hit.modelData.row.w === "volume" ? volume : control
                    }

                    Component {
                        id: control

                        SettingsEntry {
                            row: hit.modelData.row
                            prefix: hit.modelData.place.name
                            joinedAbove: hit.index > 0
                            joinedBelow: hit.index < root.hits.length - 1
                            onOpened: root.openHit(hit.modelData.row)
                        }
                    }

                    Component {
                        id: volume

                        VolumeWidget {
                            row: hit.modelData.row
                            prefix: hit.modelData.place.name
                            joinedAbove: hit.index > 0
                            joinedBelow: hit.index < root.hits.length - 1
                            onOpened: root.openHit(hit.modelData.row)
                        }
                    }

                    Component {
                        id: link

                        SettingsRowFrame {
                            card: true
                            prefix: hit.modelData.place.name
                            label: Catalogue.labelOf(hit.modelData.row)
                            joinedAbove: hit.index > 0
                            joinedBelow: hit.index < root.hits.length - 1
                            onActivated: root.openHit(hit.modelData.row)
                            onOpened: root.openHit(hit.modelData.row)

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "arrow_forward"
                                color: Appearance.colour.textDim
                            }
                        }
                    }

                    SquircleRect {
                        x: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4
                        height: 24
                        pill: "object"
                        color: Appearance.colour.chosen
                        visible: root.current === hit.index
                    }
                }
            }

            Item {
                width: 1
                height: 6
                visible: root.hits.length > 0 && root.asks
            }

            SquircleRect {
                id: asker

                Accessible.role: Accessible.Button
                Accessible.name: words.text
                Accessible.onPressAction: SettingsAsk.ask(root.text)

                readonly property bool on: root.current === root.hits.length || press.containsMouse

                width: body.width
                height: Math.max(56, words.implicitHeight + 28)
                visible: root.asks
                radius: Appearance.rounding.large * 0.8
                color: asker.on ? Appearance.colour.chosen : Appearance.colour.tile

                Icon {
                    id: star

                    x: 20
                    anchors.verticalCenter: parent.verticalCenter
                    name: "auto_awesome"
                    fill: 1
                    color: words.color
                }

                StyledText {
                    id: words

                    Accessible.ignored: true
                    x: star.x + star.width + Appearance.padding.normal
                    width: parent.width - x - 20
                    anchors.verticalCenter: parent.verticalCenter
                    text: SettingsAsk.busy ? "Working" : SettingsAsk.answer && SettingsAsk.asked === root.text ? SettingsAsk.answer : `Ask ${SettingsAsk.name}: ${root.text}`
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: asker.on ? Appearance.colour.onChosen : Appearance.colour.text
                }

                MouseArea {
                    id: press

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SettingsAsk.ask(root.text)
                }
            }
        }
    }
}
