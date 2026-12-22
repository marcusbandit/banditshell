import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import qs.modules.settings.window
import "../../catalogue.js" as Catalogue

Item {
    id: root

    required property ScreenMap map

    property var drawn: []

    readonly property var row: root.map.recent && !root.drawn.includes(root.map.recent) ? Catalogue.ROW_BY_KEY[root.map.recent] ?? null : null
    property var kept: null

    onRowChanged: if (root.row)
        root.kept = root.row

    visible: here.value > 0
    opacity: here.value
    width: fact.width
    height: fact.height

    Follow {
        id: here

        target: root.row ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
    }

    MapFact {
        id: fact

        readonly property var value: root.kept ? SettingsState.v(root.kept.k) : null

        room: root.map.across * 0.8
        icon: root.kept?.icon ?? ""
        on: root.kept?.kind !== "toggle" || !!fact.value
        loud: true
        text: !root.kept ? "" : `${Catalogue.sentence(Catalogue.labelOf(root.kept))}: ${Catalogue.sentence(String(Catalogue.show(root.kept, fact.value, SettingsState) ?? ""))}`
    }
}
