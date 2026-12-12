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
    property string heard: ""
    property var cues: []

    signal reached(real top, real bottom)

    property real clock: 0
    property var last: null
    property string card: ""
    property bool finished: false
    property bool holding: false
    readonly property var stopped: {
        root.words.width;
        root.words.contentHeight;
        return root.heard && !root.finished ? Logic.placeOf(root.words.getText(0, root.words.length), root.heard, root.cues) : null;
    }
    readonly property var shownPlace: root.voice || root.holding ? root.last : root.stopped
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

    function follow(): void {
        const id = root.voice?.id ?? "";
        if (root.voice) {
            hold.stop();
            root.holding = false;
            root.finished = false;
            if (id !== root.card)
                root.last = null;
        } else if (root.last) {
            root.finished = Logic.saidAll(root.words.getText(0, root.words.length), root.last, root.cues);
            root.holding = !root.finished;
            if (root.holding)
                hold.restart();
            else
                root.last = null;
        }
        root.card = id;
    }

    function settle(): void {
        const place = root.shownPlace;
        if (!place)
            return;
        const from = root.words.positionToRectangle(place.start);
        const to = root.words.positionToRectangle(place.end);
        const y = root.words.y + from.y + from.height;
        const glides = shown.value > 0.5 && Math.abs(mark.y - y) < 1;
        mark.y = y;
        left.target = root.words.x + from.x;
        reach.target = Math.max(4, to.y === from.y ? to.x - from.x : root.words.width - from.x);
        if (!glides) {
            left.snap();
            reach.snap();
        }
        depth.target = root.words.y + from.y + from.height;
        if (edge.value < 0.5)
            depth.snap();
        if (root.voice)
            root.reached(from.y, from.y + from.height);
    }

    Component.onCompleted: root.follow()
    onVoiceChanged: root.follow()
    onPlaceChanged: if (root.place)
        root.last = root.place
    onShownPlaceChanged: root.settle()
    onHeardChanged: {
        root.finished = false;
        if (root.heard)
            root.holding = false;
    }

    Timer {
        id: hold

        interval: 8000
        onTriggered: if (Diablo.voice)
            hold.restart();
        else
            root.holding = false
    }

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

        target: root.place || !root.voice && root.shownPlace ? 1 : 0
        epsilon: 0.01
    }

    Follow {
        id: depth
    }

    Follow {
        id: edge

        target: root.shownPlace ? 1 : 0
        epsilon: 0.01
    }

    SquircleRect {
        x: -Math.round((Appearance.padding.card + width) / 2)
        width: 3
        height: depth.value
        pill: "object"
        color: root.worn
        opacity: edge.value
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
