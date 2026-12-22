pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components

Item {
    id: root

    required property string key
    property string icon: ""
    property string label: ""
    property string group: ""
    property bool shown: true
    property rect place: Qt.rect(0, 0, 0, 0)
    property bool dragged: false

    readonly property bool plated: root.group === "tiles" || root.wide
    property bool wide: false
    readonly property real chipNeed: Math.ceil(Appearance.padding.normal * 2 + Appearance.icon.small * 2 + words.advanceWidth + Appearance.padding.small * 2)
    readonly property real dot: root.shown ? 32 : Appearance.icon.small
    readonly property real inset: root.shown ? root.group === "tiles" ? (root.height - 32) / 2 : 10 : Appearance.padding.normal
    readonly property bool broad: root.group === "tiles" && root.shown
    readonly property bool level: root.group === "levels" && root.shown

    property real pulledX: 0
    property real pulledY: 0
    property real grabX: 0
    property real grabY: 0

    signal pressed
    signal carried(real x, real y)
    signal dropped
    signal nudged(int steps)
    signal asked(real x, real y)

    readonly property bool keyable: true
    readonly property string adjusts: root.shown ? "horizontal" : ""

    function press(): void {
        root.pressed();
    }

    function adjust(steps: int): void {
        root.nudged(steps);
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.shown
    Accessible.onPressAction: root.pressed()
    Accessible.onToggleAction: root.pressed()

    x: root.dragged ? root.pulledX : atX.value
    y: root.dragged ? root.pulledY : atY.value
    z: root.dragged ? 2 : atX.settled && atY.settled ? 0 : 1
    width: atWidth.value
    height: atHeight.value

    onDraggedChanged: if (!root.dragged) {
        atX.value = root.pulledX;
        atY.value = root.pulledY;
    }

    component Glide: Follow {
        speed: Appearance.animation.revealSpeed
        startsAtTarget: true
    }

    Glide {
        id: atX

        target: root.place.x
    }

    Glide {
        id: atY

        target: root.place.y
    }

    Glide {
        id: atWidth

        target: root.place.width
    }

    Glide {
        id: atHeight

        target: root.place.height
    }

    TextMetrics {
        id: words

        font: title.font
        text: root.label
    }

    SquircleRect {
        anchors.fill: parent
        visible: root.broad
        radius: 24
        color: tone.value
        rim: 1
    }

    SquircleRect {
        anchors.fill: parent
        visible: !root.broad
        pill: "object"
        color: tone.value
        rim: root.wide || root.level || !root.shown || root.dragged ? 1 : 0
    }

    FollowColour {
        id: tone

        target: root.dragged ? Appearance.colour.surfaceSolid : pointer.pressed ? Appearance.colour.fillStronger : pointer.containsMouse ? Appearance.colour.fillStrong : root.plated || root.level || !root.shown ? Appearance.colour.fill : Qt.alpha(Appearance.colour.fill, 0)
        speed: Appearance.animation.revealSpeed
    }

    FocusMark {
        id: ring

        shown: root.activeFocus
        radius: (root.broad ? 24 : root.height / 2) + ring.reach
    }

    SquircleRect {
        visible: root.level
        width: root.height + (root.width - root.height) * ({
                volume: 0.55,
                brightness: 0.75,
                nightlight: 0.35
            })[root.key]
        height: root.height
        pill: "object"
        color: Appearance.colour.chosen
    }

    SquircleRect {
        id: button

        x: root.level ? (root.height - width) / 2 : root.inset
        anchors.verticalCenter: parent.verticalCenter
        width: root.dot
        height: root.dot
        pill: "object"
        color: root.shown && !root.level ? Appearance.colour.chosen : "transparent"

        Icon {
            anchors.centerIn: parent
            name: root.icon
            fill: root.shown ? 1 : 0
            size: Appearance.icon.small
            color: root.shown ? Appearance.colour.onChosen : Appearance.colour.textDim
        }
    }

    StyledText {
        id: title

        Accessible.ignored: true
        x: button.x + button.width + (root.shown ? Appearance.padding.normal : Appearance.padding.small)
        width: Math.max(0, (badge.visible ? badge.x : root.width - 4) - x)
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.level
        elide: Text.ElideRight
        text: root.label
        color: root.shown ? Appearance.colour.text : Appearance.colour.textDim
    }

    Icon {
        id: badge

        visible: !root.shown || root.level || title.x + words.advanceWidth < x
        x: root.width - width - (root.shown ? root.level ? 12 : root.group === "tiles" ? 14 : 8 : Appearance.padding.normal)
        anchors.verticalCenter: parent.verticalCenter
        name: root.shown ? "remove" : "add"
        size: Appearance.icon.small
        color: pointer.containsMouse || root.activeFocus ? Appearance.colour.text : Appearance.colour.textFaint
    }

    MouseArea {
        id: pointer

        property bool moved: false

        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: root.shown
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.dragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: mouse => {
            pointer.moved = false;
            root.grabX = mouse.x;
            root.grabY = mouse.y;
        }
        onPositionChanged: mouse => {
            if (!(pointer.pressedButtons & Qt.LeftButton) || !root.shown)
                return;
            if (!pointer.moved && Math.hypot(mouse.x - root.grabX, mouse.y - root.grabY) < 6)
                return;
            const at = pointer.mapToItem(root.parent, mouse.x, mouse.y);
            pointer.moved = true;
            root.pulledX = at.x - root.grabX;
            root.pulledY = at.y - root.grabY;
            root.carried(root.pulledX + root.width / 2, root.pulledY + root.height / 2);
        }
        onReleased: if (pointer.moved)
            root.dropped()
        onCanceled: if (pointer.moved)
            root.dropped()
        onClicked: mouse => {
            if (pointer.moved)
                return;
            if (mouse.button === Qt.RightButton)
                root.asked(mouse.x, mouse.y);
            else
                root.pressed();
        }
    }
}
