import QtQuick
import qs.config
import qs.components
import qs.modules.controls
import "catalogue.js" as Catalogue

Item {
    id: root

    Accessible.role: Accessible.Button
    Accessible.name: root.tip.charAt(0).toUpperCase() + root.tip.slice(1)
    Accessible.checked: root.on
    Accessible.onPressAction: if (root.enabled)
        root.clicked()

    property string icon: ""
    property string tip: ""
    property bool on: false
    property bool turned: false
    property real size: 36
    property bool repeats: false
    property color tint: Appearance.colour.textFaint

    signal clicked

    readonly property bool hovered: pointer.containsMouse && root.enabled

    implicitWidth: root.size
    implicitHeight: root.size

    opacity: root.enabled ? 1 : Appearance.opacity.disabled

    SquircleRect {
        anchors.fill: parent
        pill: "object"
        color: root.on ? SettingsLook.hue : Appearance.colour.fill
        opacity: backdrop.value

        Follow {
            id: backdrop

            target: root.on || root.hovered ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        fill: root.on ? 1 : 0
        color: glyphTone.value
        rotation: flip.value

        Follow {
            id: flip

            target: root.turned ? 180 : 0
            speed: Appearance.animation.trackSpeed
            startsAtTarget: true
        }

        FollowColour {
            id: glyphTone

            target: root.on ? SettingsLook.inkOn(SettingsLook.hue) : root.hovered ? Appearance.colour.text : root.tint
            speed: Appearance.animation.revealSpeed
        }
    }

    scale: press.value

    Follow {
        id: press

        target: pointer.pressed && root.enabled ? 0.92 : 1
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor

        property bool repeated: false

        onPressed: {
            pointer.repeated = false;
            if (root.repeats) {
                again.interval = 400;
                again.restart();
            }
        }
        onReleased: again.stop()
        onCanceled: again.stop()
        onClicked: if (!pointer.repeated)
            root.clicked()
    }

    Timer {
        id: again

        repeat: true
        onTriggered: {
            if (!root.enabled) {
                again.stop();
                return;
            }
            pointer.repeated = true;
            again.interval = 100;
            root.clicked();
        }
    }

    HoverTip {
        host: root
        text: Catalogue.sentence(root.tip)
        asked: pointer.containsMouse
    }
}
