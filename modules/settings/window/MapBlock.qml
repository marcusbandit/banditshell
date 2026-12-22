import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../places.js" as Places

Item {
    id: root

    required property string part
    required property ScreenMap map
    required property rect rest
    property rect opened: root.rest
    property point leaves: Qt.point(0, 1)

    property bool present: true
    property bool plain: false
    property bool stays: false
    property real radius: Math.max(6, root.map.unit * 2)
    property real topLeft: root.radius
    property real topRight: root.radius
    property real bottomLeft: root.radius
    property real bottomRight: root.radius

    readonly property var place: Places.PLACE_BY_ID[root.part]
    readonly property bool focused: root.map.subject === root.part
    readonly property bool away: root.map.alone && !root.focused
    readonly property bool hot: root.map.pointed === root.part && !root.away
    readonly property real focal: focusing.value
    readonly property color hue: SettingsLook.hueOf(root.part)
    readonly property color skin: root.present ? SettingsLook.pane : Qt.alpha(SettingsLook.pane, 0.3)
    readonly property color ink: root.present ? Appearance.colour.text : Appearance.colour.textDim
    readonly property color faint: Qt.alpha(Appearance.colour.text, 0.2)
    readonly property color outline: root.hot ? Appearance.colour.text : SettingsLook.line
    readonly property real outlineWidth: root.hot ? 2 : 1

    readonly property rect aim: root.focused ? root.opened : root.rest

    default property alias content: inside.data

    Accessible.role: Accessible.Button
    Accessible.name: root.place.name
    Accessible.selected: root.focused
    Accessible.ignored: root.away
    Accessible.onPressAction: root.map.picked(root.part)

    x: atX.value * root.map.across + root.leaves.x * leaving.value * root.map.across * 0.12
    y: atY.value * root.map.down + root.leaves.y * leaving.value * root.map.down * 0.12
    width: atWidth.value * root.map.across
    height: atHeight.value * root.map.down
    opacity: root.stays ? 1 : 1 - leaving.value
    visible: opacity > 0
    enabled: !root.away

    component Place: Follow {
        speed: Appearance.animation.revealSpeed
        epsilon: 0.0005
        startsAtTarget: true
    }

    Place {
        id: atX

        target: root.aim.x / root.map.across
    }

    Place {
        id: atY

        target: root.aim.y / root.map.down
    }

    Place {
        id: atWidth

        target: root.aim.width / root.map.across
    }

    Place {
        id: atHeight

        target: root.aim.height / root.map.down
    }

    Place {
        id: leaving

        target: root.away && !root.stays ? 1 : 0
        epsilon: 0.004
    }

    Place {
        id: focusing

        target: root.focused ? 1 : 0
        epsilon: 0.004
    }

    SquircleRect {
        anchors.fill: parent
        visible: !root.plain
        topLeftRadius: root.topLeft
        topRightRadius: root.topRight
        bottomLeftRadius: root.bottomLeft
        bottomRightRadius: root.bottomRight
        color: root.skin
        stroke: root.outline
        strokeWidth: root.outlineWidth
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.map.pointed = root.part
        onExited: if (root.map.pointed === root.part)
            root.map.pointed = ""
        onClicked: root.map.picked(root.part)
    }

    Item {
        id: inside

        anchors.fill: parent
    }
}
