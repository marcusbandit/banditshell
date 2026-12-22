import QtQuick
import qs.config
import qs.components
import "../places.js" as Places

Item {
    id: root

    required property ScreenMap map

    readonly property string wanted: root.map.alone && !Places.PLACE_BY_ID[root.map.subject]?.part ? root.map.subject : ""

    function draw(): void {
        if (!root.wanted)
            return;
        picture.setSource(Qt.resolvedUrl(`pictures/${root.wanted.charAt(0).toUpperCase()}${root.wanted.slice(1)}Picture.qml`), {
            map: root.map,
            shown: root.wanted
        });
    }

    onWantedChanged: root.draw()
    Component.onCompleted: root.draw()

    visible: here.value > 0
    opacity: here.value

    Follow {
        id: here

        target: root.wanted ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
        startsAtTarget: true
        onValueChanged: if (here.value === 0 && !root.wanted)
            picture.source = ""
    }

    Loader {
        id: picture

        anchors.fill: parent
        scale: 0.94 + 0.06 * here.value
    }
}
