import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue

Knob {
    id: root

    SquircleRect {
        id: box

        function ask(): void {
            SettingsView.askMenu(box, root.choices.map((o, i) => ({
                        icon: "radio_button_unchecked",
                        label: String(o[1]),
                        run: () => root.pick(i)
                    })), root.current);
        }

        Accessible.role: Accessible.ComboBox
        Accessible.name: `${Catalogue.labelOf(root.row)}, ${root.words}`
        Accessible.onPressAction: box.ask()

        width: root.width
        height: SettingsLook.control
        radius: Appearance.rounding.normal
        color: pointer.containsMouse ? Appearance.colour.fillStrong : Appearance.colour.fill
        rim: 1

        StyledText {
            Accessible.ignored: true
            x: 14
            width: parent.width - 28 - mark.width
            anchors.verticalCenter: parent.verticalCenter
            text: root.words
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }

        Icon {
            id: mark

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            name: "unfold_more"
            color: Appearance.colour.textDim
        }

        MouseArea {
            id: pointer

            Accessible.ignored: true
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: box.ask()
        }
    }
}
