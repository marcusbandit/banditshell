import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../catalogue.js" as Catalogue

MapFact {
    id: root

    required property ScreenMap map
    property var keys: []
    property bool above: false

    readonly property var last: SettingsState.changes[0] ?? null
    readonly property bool telling: !!root.last && root.map.recent !== "" && root.map.recent === root.last.k && root.keys.includes(root.map.recent)
    property var held: null

    onTellingChanged: root.keep()
    onLastChanged: root.keep()

    function keep(): void {
        if (root.telling)
            root.held = root.last;
    }

    anchors.horizontalCenter: parent.horizontalCenter
    y: root.above ? (height + root.map.gap * 1.5) * shown.value - height : root.map.down - (height + root.map.gap * 1.5) * shown.value
    visible: shown.value > 0.01
    icon: Catalogue.ROW_BY_KEY[root.held?.k ?? ""]?.icon ?? "tune"
    text: root.held ? `${Catalogue.sentence(String(root.held.label))}: ${Catalogue.sentence(String(root.held.to))}` : ""
    loud: true
    room: root.map.across - root.map.gap * 4

    Follow {
        id: shown

        target: root.telling ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
    }
}
