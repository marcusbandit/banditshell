import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue

Item {
    id: root

    property var row: ({})

    readonly property string key: root.row.k ?? ""
    readonly property bool on: !!SettingsState.v(root.key)
    readonly property string label: Catalogue.labelOf(root.row)
    readonly property bool keyable: true
    readonly property bool flashing: !!SettingsView.flash && SettingsView.flash.uid === root.row.uid

    function press(): void {
        SettingsState.set(root.key, !root.on);
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.focusable: true
    Accessible.onPressAction: root.press()
    Accessible.onToggleAction: root.press()

    height: 64

    FocusMark {
        shown: root.activeFocus || root.flashing
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
        rim: 0.7
    }

    SettingsPlate {
        id: plate

        x: 10
        anchors.verticalCenter: parent.verticalCenter
        size: 40
        icon: root.row.icon ?? ""
        hue: Appearance.colour.textDim
        on: root.on
    }

    StyledText {
        Accessible.ignored: true
        x: plate.x + plate.width + 8
        width: root.width - x - 4
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        color: root.on ? Appearance.colour.text : Appearance.colour.textDim
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.press();
            else if (Catalogue.changed(root.on, SettingsState.defaultOf(root.key)))
                SettingsView.askMenuAt(root, mouse.x, mouse.y, [
                    {
                        icon: "restart_alt",
                        label: "Reset to default",
                        run: () => SettingsState.reset(root.key)
                    }
                ], -1);
        }
    }
}
