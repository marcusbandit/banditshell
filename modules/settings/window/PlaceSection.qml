import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

Column {
    id: root

    property var section: null
    property string place: ""
    property string title: ""
    property Component content: null

    readonly property bool open: SettingsView.sectionOpen(root.place, root.section.title)
    readonly property int count: root.section.rows.filter(r => Catalogue.present(r, SettingsState) && Catalogue.present(r.group, SettingsState)).length

    visible: root.count > 0

    function turn(): void {
        SettingsView.setSection(root.place, root.section.title, !root.open);
    }

    Item {
        Accessible.role: Accessible.Button
        Accessible.name: heading.text
        Accessible.checkable: true
        Accessible.checked: root.open
        Accessible.onPressAction: root.turn()
        Accessible.onToggleAction: root.turn()

        width: root.width
        height: 56

        HoverHandler {
            id: hover
        }

        StyledText {
            id: heading

            Accessible.ignored: true
            x: 20
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 80
            elide: Text.ElideRight
            text: root.title || (root.open ? "Less" : `${root.count} more`)
            font.weight: Font.DemiBold
            color: hover.hovered || root.open ? Appearance.colour.text : Appearance.colour.textDim
        }

        Icon {
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: parent.verticalCenter
            name: "expand_more"
            rotation: turn.value
            color: hover.hovered || root.open ? Appearance.colour.text : Appearance.colour.textDim

            Follow {
                id: turn

                target: root.open ? 180 : 0
                speed: Appearance.animation.trackSpeed
                startsAtTarget: true
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.turn()
        }
    }

    Item {
        width: root.width
        height: unroll.value * (rows.height + (root.title ? Appearance.padding.small : 0))
        visible: height > 0.5
        clip: unroll.value < 1

        Follow {
            id: unroll

            target: root.open ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        Loader {
            id: rows

            width: root.width
            active: root.open || unroll.value > 0

            sourceComponent: root.content ?? plain

            Component {
                id: plain

                SettingsRows {
                    rows: root.section.rows
                }
            }
        }
    }
}
