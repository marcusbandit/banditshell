import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

Item {
    id: root

    required property string setting
    default property alias content: slot.data

    readonly property var row: Places.rowFor(root.setting)
    readonly property var value: SettingsState.v(root.setting)
    readonly property var choices: Catalogue.options(root.row, SettingsState)
    readonly property int current: root.choices.findIndex(o => Catalogue.same(o[0], root.value))
    readonly property string words: root.current < 0 ? String(root.value ?? "") : String(root.choices[root.current][1])
    readonly property bool off: !!Catalogue.val(root.row.dis, SettingsState)
    readonly property bool pending: !!Catalogue.val(root.row.pending, SettingsState)

    function pick(index: int): void {
        if (index >= 0 && index < root.choices.length)
            SettingsState.set(root.setting, root.choices[index][0]);
    }

    implicitHeight: 30 + slot.childrenRect.height
    height: implicitHeight
    enabled: !root.off
    opacity: root.off ? Appearance.opacity.disabled : 1

    PageSetting {
        Accessible.ignored: true
        anchors.fill: parent
        headed: false
        row: root.row
        z: -1
    }

    Row {
        spacing: 8

        StyledText {
            text: Catalogue.labelOf(root.row)
            color: Appearance.colour.textDim
        }

        SquircleRect {
            Accessible.role: Accessible.StaticText
            Accessible.name: "Needs Apply"
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            pill: "object"
            visible: root.pending
            color: Appearance.colour.chosen
        }
    }

    Item {
        id: slot

        y: 30
        width: root.width
        height: childrenRect.height
    }
}
