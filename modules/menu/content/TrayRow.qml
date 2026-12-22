import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.components
import qs.modules.controls

Item {
    id: root

    Accessible.role: !root.checkable ? Accessible.Button : root.oneOfMany ? Accessible.RadioButton : Accessible.CheckBox
    Accessible.name: root.label
    Accessible.description: root.detail
    Accessible.focusable: root.keyable
    Accessible.checkable: root.checkable
    Accessible.checked: root.checked
    Accessible.onPressAction: if (root.interactive && root.visible)
        root.press()

    property bool checkable: false
    property bool checked: false
    property bool oneOfMany: false

    property string label: ""
    property string detail: ""
    property string icon: ""
    property string iconSource: ""
    property string trailingIcon: ""
    property real trailingTurn: 0
    property Component mark: null

    property bool heads: false
    property bool alarm: false
    property bool interactive: true
    property bool opens: true
    property bool closes: true

    signal activated

    readonly property bool keyable: root.interactive
    readonly property bool hovered: root.interactive && pointer.containsMouse
    readonly property bool lit: root.hovered || root.activeFocus

    readonly property real inset: Appearance.padding.normal
    readonly property real gutter: Appearance.font.iconSize
    readonly property real labelX: root.inset * 2 + root.gutter
    readonly property real trailingRoom: root.trailingIcon ? root.gutter + root.inset : 0
    readonly property real naturalWidth: Math.ceil(root.labelX + title.implicitWidth + root.trailingRoom + root.inset)

    readonly property color tone: !root.interactive && !root.heads ? Appearance.colour.textGhost : root.alarm ? Appearance.colour.alarm : root.lit || root.heads ? Appearance.colour.text : Appearance.colour.textDim

    function press(): void {
        root.activated();
    }

    implicitHeight: Math.max(root.gutter, words.implicitHeight) + Appearance.padding.small

    SquircleRect {
        anchors.fill: parent
        topLeftRadius: root.opens ? Appearance.rounding.normal : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.closes ? Appearance.rounding.normal : 0
        bottomRightRadius: bottomLeftRadius
        color: plate.value

        FollowColour {
            id: plate

            target: !root.lit ? Appearance.colour.tile : root.alarm ? Appearance.colour.alarmFill : Appearance.colour.fillStronger
            speed: Appearance.animation.revealSpeed
        }
    }

    FocusMark {
        shown: root.activeFocus
        z: 1
    }

    FollowColour {
        id: ink

        target: root.tone
        speed: Appearance.animation.revealSpeed
    }

    Item {
        id: gutter

        x: root.inset
        y: words.y + (title.height - height) / 2
        width: root.gutter
        height: root.gutter

        Loader {
            anchors.centerIn: parent
            active: !!root.mark
            sourceComponent: root.mark
        }

        Icon {
            anchors.centerIn: parent
            visible: !!root.icon && !root.mark
            name: root.icon
            color: ink.value
        }

        Image {
            anchors.fill: parent
            visible: !root.icon && !root.mark && status === Image.Ready
            source: root.iconSource
            sourceSize.width: width * Screen.devicePixelRatio
            sourceSize.height: height * Screen.devicePixelRatio
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            opacity: root.interactive ? 1 : 0.4

            layer.enabled: colours.value < 1 && !!root.iconSource
            layer.effect: MultiEffect {
                saturation: colours.value - 1
            }

            Follow {
                id: colours

                target: root.lit ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: 0.005
            }
        }
    }

    Column {
        id: words

        x: root.labelX
        width: root.width - x - root.trailingRoom - root.inset
        anchors.verticalCenter: parent.verticalCenter

        StyledText {
            id: title

            Accessible.ignored: true
            width: parent.width
            text: root.label
            color: ink.value
            elide: Text.ElideRight
        }

        StyledText {
            Accessible.ignored: true
            width: parent.width
            visible: !!text
            text: root.detail
            color: Appearance.colour.textFaint
            elide: Text.ElideRight
        }
    }

    Icon {
        anchors.right: parent.right
        anchors.rightMargin: root.inset
        y: gutter.y + (gutter.height - height) / 2
        visible: !!root.trailingIcon
        name: root.trailingIcon
        color: root.lit ? Appearance.colour.text : Appearance.colour.textFaint
        rotation: root.trailingTurn
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    HoverTip {
        host: root
        asked: pointer.containsMouse && title.truncated
        text: title.truncated ? root.label : ""
    }
}
