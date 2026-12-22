import QtQuick
import qs.config
import qs.components

Item {
    id: root

    property string icon
    property bool active: false
    property bool alert: false
    property bool alarm: false
    property bool warning: false
    property bool available: true
    property bool clickable: true

    property Component mark: null

    signal activated
    signal scrolled(var wheel)

    readonly property bool hovered: mouse.containsMouse

    property color hue: "transparent"

    Accessible.role: root.clickable ? Accessible.Button : Accessible.Graphic
    Accessible.onPressAction: if (root.enabled && root.clickable)
        root.activated()

    readonly property bool wearsHue: Appearance.hued && root.hue.a > 0 && root.active && (root.hovered || Appearance.huedAtRest)

    readonly property color markColour: !root.available ? Appearance.colour.textFaint : root.alarm ? Appearance.colour.alarm : root.warning ? Appearance.colour.warning : root.alert ? Appearance.colour.accent : root.wearsHue ? root.hue : root.hovered || root.active ? Appearance.colour.text : Appearance.colour.textDim

    implicitWidth: drawing.width
    implicitHeight: drawing.height

    Item {
        id: drawing

        anchors.centerIn: parent
        width: Appearance.sizes.statusSlot
        height: Appearance.sizes.statusSlot

        Icon {
            anchors.centerIn: parent
            visible: !root.mark
            name: root.icon
            color: markTone.value

            FollowColour {
                id: markTone

                target: root.markColour
                speed: Appearance.animation.revealSpeed
            }
        }

        Loader {
            anchors.centerIn: parent
            active: !!root.mark
            sourceComponent: root.mark

            onLoaded: item.colour = Qt.binding(() => root.markColour)
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        anchors.topMargin: -Appearance.sizes.statusGap / 2
        anchors.bottomMargin: -Appearance.sizes.statusGap / 2
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.clickable)
            root.activated()

        onWheel: wheel => {
            root.scrolled(wheel);
            wheel.accepted = true;
        }
    }

}
