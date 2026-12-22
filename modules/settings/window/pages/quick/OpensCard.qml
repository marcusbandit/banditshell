pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property var row: null
    property bool arc: false
    property bool chosen: false
    property string label: ""

    readonly property bool keyable: true
    readonly property color ink: root.chosen ? Appearance.colour.onChosen : Appearance.colour.text

    signal picked
    signal asked(real x, real y)

    function press(): void {
        root.picked();
    }

    Accessible.role: Accessible.RadioButton
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.chosen
    Accessible.onPressAction: root.picked()

    implicitHeight: 150

    SettingsTile {
        id: plate

        anchors.fill: parent
        color: tone.value
        rim: root.chosen ? 0 : 0.7
    }

    FollowColour {
        id: tone

        target: root.chosen ? Appearance.colour.chosen : pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
        speed: Appearance.animation.revealSpeed
    }

    FocusMark {
        id: ring

        shown: root.activeFocus
        radius: Appearance.rounding.normal + ring.reach
    }

    Item {
        id: screen

        readonly property real reach: height * 0.21 * (0.7 + 0.3 * SettingsState.v("arcSize"))
        readonly property real band: height * 0.17 * (0.7 + 0.3 * SettingsState.v("arcSize"))

        anchors.top: parent.top
        anchors.bottom: words.top
        anchors.margins: Appearance.padding.large
        anchors.bottomMargin: Appearance.padding.small
        anchors.right: parent.right
        anchors.left: parent.left
        clip: true

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.small
            color: Qt.alpha(root.ink, 0.08)
            stroke: Qt.alpha(root.ink, 0.3)
            strokeWidth: 1
        }

        Shape {
            anchors.fill: parent
            visible: root.arc
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: root.ink
                strokeWidth: screen.band
                capStyle: ShapePath.FlatCap

                PathAngleArc {
                    centerX: screen.width
                    centerY: screen.height / 2
                    radiusX: screen.reach
                    radiusY: screen.reach
                    startAngle: 90
                    sweepAngle: 180
                }
            }
        }

        SquircleRect {
            visible: !root.arc
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: height * 0.72
            height: parent.height * 0.76
            topRightRadius: 0
            bottomRightRadius: 0
            radius: 8
            color: root.ink
        }
    }

    StyledText {
        id: words

        Accessible.ignored: true
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Appearance.padding.large
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        color: root.ink
        font.weight: Font.DemiBold
    }

    MouseArea {
        id: pointer

        Accessible.ignored: true
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.asked(mouse.x, mouse.y);
            else
                root.picked();
        }
    }
}
