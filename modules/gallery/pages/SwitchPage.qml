pragma ComponentBehavior: Bound

import QtQuick
import qs.components
import qs.config

Item {
    id: page

    property bool checked: true

    readonly property var knobs: [
        {
            kind: "toggle",
            prop: "checked",
            label: "checked",
            initial: true
        }
    ]

    Toggle {
        id: ctl

        Accessible.name: "Sample switch"

        anchors.centerIn: parent
        checked: page.checked
        onToggled: page.checked = !page.checked
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: ctl.bottom
        anchors.topMargin: Appearance.padding.normal
        text: page.checked ? "on" : "off"
        color: Appearance.colour.textFaint
    }
}
