import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string icon: ""
    property string glyph: ""
    property string title: ""
    property string note: ""
    property string primary: ""
    property string family: Appearance.font.family

    signal primed
    signal asked
    signal noteTapped

    readonly property bool noteHovered: noteHover.hovered && root.note !== ""

    implicitHeight: Math.max(Appearance.sizes.rowHeight, actionsKey.height + Appearance.padding.small * 2)

    Separator {
        width: parent.width
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.right: actions.left
        anchors.rightMargin: Appearance.padding.large
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.padding.normal

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== "" || root.glyph !== ""
            name: root.icon
            glyph: root.glyph
            size: Appearance.icon.normal
            color: Appearance.colour.textDim
        }

        StyledText {
            Accessible.role: root.note !== "" ? Accessible.Button : Accessible.StaticText
            Accessible.onPressAction: if (root.note !== "")
                root.noteTapped()

            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - x)
            text: root.note || root.title
            font.family: root.family
            font.pixelSize: Appearance.font.size.small
            color: root.note ? Appearance.colour.text : Appearance.colour.textDim
            elide: Text.ElideRight

            HoverHandler {
                id: noteHover

                enabled: root.note !== ""
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: root.note !== ""
                onTapped: root.noteTapped()
            }
        }
    }

    Row {
        id: actions

        anchors.right: parent.right
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.padding.large

        Row {
            Accessible.role: Accessible.Button
            Accessible.name: root.primary
            Accessible.description: "Enter"
            Accessible.onPressAction: if (root.primary !== "")
                root.primed()

            visible: root.primary !== ""
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.small

            StyledText {
                Accessible.ignored: true

                anchors.verticalCenter: parent.verticalCenter
                text: root.primary
                font.family: root.family
                font.pixelSize: Appearance.font.size.small
                color: primeHover.hovered ? Appearance.colour.text : Appearance.colour.textDim
            }

            Keycap {
                anchors.verticalCenter: parent.verticalCenter
                text: "Enter"
            }

            HoverHandler {
                id: primeHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: root.primed()
            }
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Appearance.stroke.line
            height: actionsKey.height
            color: Appearance.colour.separator
        }

        Row {
            Accessible.role: Accessible.Button
            Accessible.name: "Actions"
            Accessible.description: "Ctrl K"
            Accessible.onPressAction: root.asked()

            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.small

            StyledText {
                Accessible.ignored: true

                anchors.verticalCenter: parent.verticalCenter
                text: "Actions"
                font.family: root.family
                font.pixelSize: Appearance.font.size.small
                color: askHover.hovered ? Appearance.colour.text : Appearance.colour.textDim
            }

            Keycap {
                id: actionsKey

                anchors.verticalCenter: parent.verticalCenter
                text: "Ctrl K"
            }

            HoverHandler {
                id: askHover

                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: root.asked()
            }
        }
    }
}
