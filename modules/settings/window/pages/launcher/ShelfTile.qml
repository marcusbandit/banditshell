import QtQuick
import qs.config
import qs.components
import qs.modules.settings

SettingsTile {
    id: root

    property string keyword: ""
    property string icon: ""
    property string title: ""
    property string body: ""
    property int lines: 1
    property bool adder: false
    property bool selected: false
    property bool dimmed: false
    property bool removable: true

    signal pressed
    signal removed

    readonly property bool keyable: true
    readonly property bool hovered: hover.hovered

    function press(): void {
        root.pressed();
    }

    function remove(): void {
        if (!root.adder && root.removable)
            root.removed();
    }

    Accessible.role: Accessible.Button
    Accessible.name: [root.title, root.keyword].filter(Boolean).join(", ")
    Accessible.selected: root.selected
    Accessible.onPressAction: root.pressed()

    height: 60 + root.lines * Appearance.font.line.small
    full: Appearance.rounding.normal
    color: root.selected ? Appearance.colour.fillStronger : root.hovered ? Appearance.colour.fillStrong : Appearance.colour.fill
    rim: 0.7

    FocusMark {
        shown: root.activeFocus
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.pressed()
    }

    Column {
        anchors.centerIn: parent
        visible: root.adder

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "add"
            color: Appearance.colour.textDim
        }

        StyledText {
            Accessible.ignored: true
            text: root.title
            color: Appearance.colour.textDim
        }
    }

    Item {
        id: inside

        anchors.fill: parent
        anchors.margins: 14
        visible: !root.adder
        opacity: root.dimmed ? Appearance.opacity.disabled : 1

        SquircleRect {
            id: cap

            visible: root.keyword !== ""
            width: root.keyword ? Math.min(said.implicitWidth + 16, inside.width * 0.5) : 0
            height: 28
            radius: Appearance.rounding.small
            color: Appearance.colour.fillStronger

            StyledText {
                id: said

                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                x: 8
                width: parent.width - 16
                elide: Text.ElideRight
                text: root.keyword
                font.weight: Font.DemiBold
            }
        }

        StyledText {
            Accessible.ignored: true
            x: cap.visible ? cap.width + 10 : 0
            y: (28 - height) / 2
            width: parent.width - x - (root.hovered ? 30 : 0)
            elide: Text.ElideRight
            text: root.title
            font.weight: Font.DemiBold
        }

        StyledText {
            Accessible.ignored: true
            y: 32
            width: parent.width
            height: root.lines * Appearance.font.line.small
            text: root.body
            wrapMode: root.lines > 1 ? Text.Wrap : Text.NoWrap
            maximumLineCount: root.lines
            elide: Text.ElideRight
            color: Appearance.colour.textDim
        }
    }

    SettingsTool {
        Accessible.name: `Remove ${root.title}`
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        visible: !root.adder && root.removable && root.hovered
        icon: "close"
        tip: "remove"
        onClicked: root.removed()
    }
}
