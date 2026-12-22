pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "boards.js" as Boards

Row {
    id: root

    Accessible.role: Accessible.StaticText
    Accessible.name: root.parts.length > 0 ? root.parts.join(" + ") : "Not set"

    property string combo: ""
    property bool listening: false

    readonly property var parts: root.listening ? ["Press keys"] : root.combo ? root.combo.split(" ").filter(Boolean).map(Boards.keyName) : []

    spacing: 4

    Repeater {
        model: root.parts

        delegate: Item {
            required property string modelData

            width: cap.implicitWidth + 12
            height: 28

            SquircleRect {
                anchors.fill: parent
                radius: Appearance.rounding.small
                color: root.listening ? Appearance.colour.chosen : Appearance.colour.fillStrong
            }

            StyledText {
                id: cap

                Accessible.ignored: true

                anchors.centerIn: parent
                text: modelData.charAt(0).toUpperCase() + modelData.slice(1)
                color: root.listening ? Appearance.colour.onChosen : Appearance.colour.text
            }
        }
    }

    StyledText {
        Accessible.ignored: true
        anchors.verticalCenter: parent.verticalCenter
        visible: root.parts.length === 0
        text: "Not set"
        color: Appearance.colour.textFaint
    }
}
