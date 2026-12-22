import QtQuick
import qs.config
import qs.components

Item {
    id: root

    required property string part
    required property DesktopStage stage

    readonly property bool lit: root.stage.lit === "" || root.stage.lit === root.part || root.stage.lit === "wallpaper"
    property real presence: 1

    opacity: shade.value * seen.value

    Follow {
        id: shade

        target: root.lit ? 1 : 0.38
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    Follow {
        id: seen

        target: root.presence
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    visible: opacity > 0

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.stage.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: root.stage.pointed(root.part)
        onExited: root.stage.unpointed(root.part)
        onClicked: root.stage.picked(root.part)
    }
}
