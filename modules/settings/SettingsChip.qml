import QtQuick
import qs.config
import qs.components

Item {
    id: root

    Accessible.role: root.adder ? Accessible.Button : root.toggles ? Accessible.CheckBox : Accessible.Grouping
    Accessible.name: root.text
    Accessible.checkable: root.toggles && !root.adder
    Accessible.checked: root.toggles && !root.adder && !root.dimmed
    Accessible.onPressAction: root.pressFromTree()
    Accessible.onToggleAction: root.pressFromTree()

    function pressFromTree(): void {
        if (root.enabled && (root.adder || root.toggles))
            root.clicked();
    }

    property string text: ""
    property string tip: ""
    property bool adder: false
    property bool dimmed: false
    property bool toggles: false

    signal removed
    signal clicked

    implicitWidth: row.implicitWidth + (root.adder ? Appearance.padding.small + Appearance.padding.normal : Appearance.padding.normal + 4)
    implicitHeight: 32

    SquircleRect {
        anchors.fill: parent
        pill: "object"
        color: root.adder ? "transparent" : Appearance.colour.fill
        stroke: root.adder ? Appearance.colour.fillStrong : "transparent"
        strokeWidth: root.adder ? Appearance.stroke.ring : 0
    }

    MouseArea {
        anchors.fill: parent
        visible: root.toggles && !root.adder
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Row {
        id: row

        opacity: root.dimmed ? 0.5 : 1

        x: root.adder ? Appearance.padding.small : Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.adder
            name: "add"
            color: hover.hovered ? Appearance.colour.text : Appearance.colour.textFaint
        }

        StyledText {
            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.adder ? (hover.hovered ? Appearance.colour.text : Appearance.colour.textFaint) : Appearance.colour.textDim
        }

        SettingsTool {
            Accessible.name: `${root.tip.charAt(0).toUpperCase()}${root.tip.slice(1)} ${root.text}`
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.adder
            size: 28
            icon: "close"
            tip: root.tip
            onClicked: root.removed()
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        visible: root.adder
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
