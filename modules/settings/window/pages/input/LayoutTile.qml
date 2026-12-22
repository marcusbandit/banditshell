import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property string code: ""
    property string icon: ""
    property string text: ""
    property bool on: false
    property bool removable: false

    signal chosen
    signal removed

    readonly property bool keyable: true
    readonly property color ink: root.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text

    function press(): void {
        root.chosen();
    }

    function remove(): void {
        if (root.removable)
            root.removed();
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.text
    Accessible.checked: root.on
    Accessible.onPressAction: root.press()

    height: SettingsLook.row

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: root.on ? Appearance.colour.chosen : hand.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
        rim: root.on ? 0 : 0.7
    }

    MouseArea {
        id: hand

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.chosen()
    }

    StyledText {
        Accessible.ignored: true
        x: 14
        y: 12
        visible: root.code !== ""
        text: root.code.toUpperCase()
        font.pixelSize: Appearance.font.size.normal
        font.weight: Font.Bold
        color: root.ink
    }

    Icon {
        x: 12
        y: 12
        visible: root.icon !== ""
        name: root.icon
        color: root.ink
    }

    StyledText {
        Accessible.ignored: true
        x: 14
        width: root.width - 28
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        text: root.text
        elide: Text.ElideRight
        color: root.ink
    }

    SettingsTool {
        x: root.width - width - 6
        y: 6
        size: 30
        visible: root.removable
        tint: root.on ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.textDim
        icon: "close"
        tip: "remove"
        onClicked: root.removed()
    }
}
