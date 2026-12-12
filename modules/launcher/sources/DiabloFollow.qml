import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    required property TextEdit words
    property color worn: Appearance.colour.text
    property var voice: null
    property var cues: []

    signal reached(real top, real bottom)

    property real clock: 0
    readonly property var places: {
        root.words.width;
        root.words.contentHeight;
        return root.voice ? Logic.placeWords(root.words.getText(0, root.words.length), root.voice.lines, root.cues) : [];
    }
    readonly property var spot: root.voice ? Logic.wordNow(root.voice.lines, root.clock, root.voice.until) : null
    readonly property var place: root.spot ? root.places[root.spot.line]?.[root.spot.word] ?? null : null

    function tick(): void {
        root.clock = Date.now() / 1000 - Diablo.voiceDelay;
    }

    function settle(): void {
        if (!root.place)
            return;
        const from = root.words.positionToRectangle(root.place.start);
        const to = root.words.positionToRectangle(root.place.end);
        const y = root.words.y + from.y + from.height;
        const glides = shown.value > 0.5 && Math.abs(mark.y - y) < 1;
        mark.y = y;
        left.target = root.words.x + from.x;
        reach.target = Math.max(4, to.y === from.y ? to.x - from.x : root.words.width - from.x);
        if (!glides) {
            left.snap();
            reach.snap();
        }
        root.reached(from.y, from.y + from.height);
    }

    onPlaceChanged: root.settle()

    FrameAnimation {
        running: root.visible && !!root.voice
        onTriggered: root.tick()
    }

    Follow {
        id: left
    }

    Follow {
        id: reach
    }

    Follow {
        id: shown

        target: root.place ? 1 : 0
        epsilon: 0.01
    }

    SquircleRect {
        id: mark

        x: left.value
        width: reach.value
        height: 3
        pill: "object"
        color: root.worn
        opacity: shown.value
    }
}
