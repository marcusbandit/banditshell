import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../places.js" as Places

Item {
    id: root

    required property string part
    required property ScreenMap map

    property bool present: true
    property bool plain: false
    property real radius: Math.max(6, root.map.unit * 2)
    property real topLeft: root.radius
    property real topRight: root.radius
    property real bottomLeft: root.radius
    property real bottomRight: root.radius

    readonly property var place: Places.PLACE_BY_ID[root.part]
    readonly property bool hot: root.map.pointed === root.part
    readonly property bool lit: root.map.subject === "" || root.map.subject === root.part || root.hot
    readonly property color hue: SettingsLook.hueOf(root.part)
    readonly property color skin: Appearance.blend(root.map.ghost, root.hue, glow.value)
    readonly property color ink: root.lit ? SettingsLook.inkOn(root.hue) : Appearance.colour.textDim
    readonly property color faint: Qt.alpha(root.ink, 0.22)

    default property alias content: inside.data

    Accessible.role: Accessible.Button
    Accessible.name: root.place.name
    Accessible.selected: root.map.subject === root.part
    Accessible.onPressAction: root.map.picked(root.part)

    opacity: root.present ? 1 : 0.6

    Follow {
        id: glow

        target: root.lit ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    SquircleRect {
        anchors.fill: parent
        visible: !root.plain
        topLeftRadius: root.topLeft
        topRightRadius: root.topRight
        bottomLeftRadius: root.bottomLeft
        bottomRightRadius: root.bottomRight
        color: root.skin
    }

    Item {
        id: inside

        anchors.fill: parent
    }

    SquircleRect {
        anchors.fill: parent
        visible: root.hot && !root.plain
        topLeftRadius: root.topLeft
        topRightRadius: root.topRight
        bottomLeftRadius: root.bottomLeft
        bottomRightRadius: root.bottomRight
        color: "transparent"
        stroke: Appearance.colour.text
        strokeWidth: 3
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
}
