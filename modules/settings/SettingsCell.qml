import QtQuick
import qs.config
import qs.components
import "catalogue.js" as Catalogue

Loader {
    id: root

    property var row: ({})
    property bool joinedAbove: false
    property bool joinedBelow: false
    property bool looseAbove: false
    property bool looseBelow: false
    property string prefix: ""

    readonly property bool tiled: root.row.kind !== "fact" && (root.row.kind !== "w" || root.row.w === "volume")
    property bool first: false
    property bool last: false
    readonly property bool loose: root.item?.loose ?? false
    readonly property bool trails: root.item?.trails ?? false
    readonly property bool shown: root.item ? root.item.visible && root.item.height > 0 : root.tiled

    width: parent ? parent.width : 0
    z: !!root.row.uid && root.row.uid === SettingsView.lifted ? 1 : 0

    sourceComponent: root.row.k === "scr:layout" ? canvas : root.row.kind === "fact" ? fact : root.row.kind === "w" ? widget : entry

    onLoaded: {
        item.width = Qt.binding(() => root.width);
        if (item.row !== undefined)
            item.row = Qt.binding(() => root.row);
        if (item.prefix !== undefined)
            item.prefix = Qt.binding(() => root.prefix);
        if (item.joinedAbove !== undefined) {
            item.joinedAbove = Qt.binding(() => root.joinedAbove);
            item.joinedBelow = Qt.binding(() => root.joinedBelow);
            item.looseAbove = Qt.binding(() => root.looseAbove);
            item.looseBelow = Qt.binding(() => root.looseBelow);
        }
    }

    Component {
        id: widget

        Item {
            id: slot

            readonly property real above: root.tiled || root.first || body.height <= 0 ? 0 : Appearance.padding.small
            readonly property real below: root.tiled || root.last || body.height <= 0 ? 0 : Appearance.padding.small

            implicitHeight: slot.above + body.height + slot.below

            Loader {
                id: body

                y: slot.above
                width: slot.width
                source: Qt.resolvedUrl(`widgets/${root.row.w.charAt(0).toUpperCase()}${root.row.w.slice(1)}Widget.qml`)

                onLoaded: {
                    item.width = Qt.binding(() => body.width);
                    if (item.row !== undefined)
                        item.row = Qt.binding(() => root.row);
                    if (item.prefix !== undefined)
                        item.prefix = Qt.binding(() => root.prefix);
                    if (root.tiled) {
                        item.joinedAbove = Qt.binding(() => root.joinedAbove);
                        item.joinedBelow = Qt.binding(() => root.joinedBelow);
                    }
                }
            }
        }
    }

    Component {
        id: canvas

        Item {
            implicitHeight: 380

            SquircleRect {
                anchors.fill: parent
                anchors.bottomMargin: Appearance.padding.small
                radius: Appearance.rounding.large
                color: Appearance.colour.fill

                ScreenCanvas {
                    anchors.fill: parent
                    editable: true
                }
            }
        }
    }

    Component {
        id: entry

        SettingsEntry {}
    }

    Component {
        id: fact

        Item {
            visible: words.text !== ""
            implicitHeight: words.text !== "" ? words.implicitHeight + Appearance.padding.small + Appearance.padding.normal : 0

            HoverHandler {
                onHoveredChanged: if (hovered && Catalogue.labelOf(root.row))
                    SettingsView.hovered = root.row
            }

            StyledText {
                id: words

                x: Appearance.padding.normal
                y: Appearance.padding.small
                width: parent.width - Appearance.padding.normal * 2
                text: Catalogue.sentence(String(Catalogue.val(root.row.text, SettingsState) ?? ""))
                color: Appearance.colour.textFaint
                wrapMode: Text.WordWrap
            }
        }
    }
}
