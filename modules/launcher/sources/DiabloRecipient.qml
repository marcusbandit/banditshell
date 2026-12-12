pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Row {
    id: root

    required property string recipient
    required property var colourOf

    signal picked(string name)

    spacing: Math.round(Appearance.padding.small / 2)

    Repeater {
        model: ["Diablo", "Milim"]

        delegate: Button {
            id: person

            required property string modelData
            readonly property bool certain: root.recipient === person.modelData
            readonly property color worn: root.colourOf(person.modelData)

            text: person.modelData
            size: 0
            family: Diablo.family
            style: person.certain ? "accent" : root.recipient ? "bare" : "plate"
            paint: person.certain ? person.worn : root.recipient ? undefined : Qt.alpha(person.worn, 0.18)
            interactive: !Diablo.offline
            opacity: root.recipient && !person.certain ? 0.5 : 1
            onClicked: root.picked(person.certain ? "" : person.modelData)
        }
    }
}
