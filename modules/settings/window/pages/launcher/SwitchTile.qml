import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue

SettingsTile {
    id: root

    property var row: null
    property string icon: ""
    property string title: ""
    property string sample: ""
    property bool plated: false

    readonly property bool on: !!SettingsState.v(root.row.k)
    readonly property bool off: !!root.row.dis?.(SettingsState)
    readonly property bool lit: root.plated && root.on
    readonly property color ink: root.lit ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
    readonly property bool flashing: SettingsView.flash?.uid === root.row.uid

    function flip(): void {
        if (!root.off)
            SettingsState.set(root.row.k, !root.on);
    }

    function press(): void {
        root.flip();
    }

    function ask(x: real, y: real): void {
        const actions = [
            {
                icon: root.on ? "toggle_off" : "toggle_on",
                label: root.on ? "Turn off" : "Turn on",
                run: () => root.flip()
            }
        ];
        if (SettingsState.offersReset(root.row.k))
            actions.push({
                icon: "restart_alt",
                label: "Reset to default",
                apart: true,
                run: () => SettingsState.reset(root.row.k)
            });
        SettingsView.askMenuAt(root, x, y, actions, -1);
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: Catalogue.labelOf(root.row)
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.onPressAction: root.flip()
    Accessible.onToggleAction: root.flip()

    readonly property bool keyable: root.plated && !root.off

    height: root.plated ? 92 : 76
    color: root.lit ? Appearance.colour.chosen : touch.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
    opacity: root.off ? Appearance.opacity.disabled : 1

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        anchors.fill: parent
        visible: opacity > 0
        opacity: glow.value
        radius: Appearance.rounding.normal
        color: Qt.alpha(Appearance.colour.chosen, 0.22)

        Follow {
            id: glow

            target: root.flashing && fade.running ? 1 : 0
            speed: Appearance.animation.settleSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }

        Timer {
            id: fade

            interval: 700
        }
    }

    onFlashingChanged: if (root.flashing)
        fade.restart()
    Component.onCompleted: if (root.flashing)
        fade.restart()

    MouseArea {
        id: touch

        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.off
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => mouse.button === Qt.RightButton ? root.ask(mouse.x, mouse.y) : root.flip()
    }

    Icon {
        id: glyph

        x: root.plated ? (root.width - width) / 2 : 16
        y: root.plated ? 16 : (root.height - height) / 2
        name: root.icon
        fill: root.on ? 1 : 0
        size: SettingsLook.glyph
        color: root.on ? root.ink : Appearance.colour.textDim
    }

    Column {
        x: root.plated ? 6 : glyph.x + glyph.width + 10
        y: root.plated ? root.height - height - 12 : (root.height - height) / 2
        width: root.plated ? root.width - 12 : root.width - x - (slide.item ? slide.width + 26 : 0)

        StyledText {
            Accessible.ignored: true
            width: parent.width
            horizontalAlignment: root.plated ? Text.AlignHCenter : Text.AlignLeft
            text: root.title
            elide: Text.ElideRight
            font.weight: Font.DemiBold
            color: root.on ? root.ink : Appearance.colour.textDim
        }

        StyledText {
            Accessible.ignored: true
            visible: root.sample !== ""
            width: parent.width
            text: root.sample
            elide: Text.ElideRight
            color: Appearance.colour.textDim
            opacity: root.on ? 1 : Appearance.opacity.disabled
        }
    }

    Loader {
        id: slide

        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        active: !root.plated

        sourceComponent: Toggle {
            Accessible.ignored: true
            zoom: 1.15
            hue: SettingsLook.hue
            ink: SettingsLook.inkOn(SettingsLook.hue)
            checked: root.on
            enabled: !root.off
            onToggled: root.flip()
        }
    }
}
