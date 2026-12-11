import QtQuick
import qs.config
import qs.components

SquircleRect {
    id: root

    property bool joinedTop: false
    property bool joinedBottom: false
    property bool joinedLeft: false
    property bool joinedRight: false
    property bool loose: false
    property bool looseAbove: false
    property bool looseBelow: false
    property bool looseLeft: false
    property bool looseRight: false
    property real full: Appearance.rounding.large
    readonly property real cap: Math.min(root.full, Math.min(root.width, root.height) / 2)
    readonly property real seamRound: Math.min(root.cap, Math.round(Appearance.rounding.small / 2))

    readonly property real topLeft: root.seamRound + (root.cap - root.seamRound) * tl.value
    readonly property real topRight: root.seamRound + (root.cap - root.seamRound) * tr.value
    readonly property real bottomLeft: root.seamRound + (root.cap - root.seamRound) * bl.value
    readonly property real bottomRight: root.seamRound + (root.cap - root.seamRound) * br.value

    function open(first: bool, firstLoose: bool, second: bool, secondLoose: bool): real {
        const shut = first && !root.loose && !firstLoose || second && !root.loose && !secondLoose;
        return shut ? 0 : 1;
    }

    topLeftRadius: root.topLeft
    topRightRadius: root.topRight
    bottomLeftRadius: root.bottomLeft
    bottomRightRadius: root.bottomRight
    cornerPower: Appearance.rounding.power

    component Corner: Spring {
        stiffness: 260
        damping: 22
        epsilon: 0.002
        onTargetChanged: if (SettingsView.reduceMotion)
            snap()
        Component.onCompleted: snap()
    }

    Corner {
        id: tl

        target: root.open(root.joinedTop, root.looseAbove, root.joinedLeft, root.looseLeft)
    }

    Corner {
        id: tr

        target: root.open(root.joinedTop, root.looseAbove, root.joinedRight, root.looseRight)
    }

    Corner {
        id: bl

        target: root.open(root.joinedBottom, root.looseBelow, root.joinedLeft, root.looseLeft)
    }

    Corner {
        id: br

        target: root.open(root.joinedBottom, root.looseBelow, root.joinedRight, root.looseRight)
    }
}
