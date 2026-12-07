pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property var words: []
    property int pixelSize: Appearance.font.size.normal
    property bool opposite: false

    property bool lit: false
    property bool moving: false
    property real time: 0
    property real lineEnd: 0
    property real rest: 1

    property color dim: Appearance.colour.textDim
    property color bright: Appearance.colour.text

    FontMetrics {
        id: metrics

        font.family: Appearance.font.family
        font.pixelSize: root.pixelSize
    }

    readonly property real space: metrics.font.pixelSize > 0 && metrics.font.family ? metrics.advanceWidth(" ") : 0
    readonly property var fitted: Lyrics.fit(root.space > 0 && root.width > 0 ? root.words.map(w => w.text) : [], text => metrics.advanceWidth(text), Math.max(1, root.width))
    readonly property var rows: Lyrics.balance(root.fitted.widths, root.space, Math.max(1, root.width), root.fitted.joined)
    readonly property real rowHeight: Math.round(root.pixelSize * Appearance.font.leading)

    implicitHeight: root.rows.length * root.rowHeight

    readonly property var pieces: {
        const f = root.fitted;
        const owner = [];
        for (let w = 0; w < f.first.length; w++) {
            const to = w + 1 < f.first.length ? f.first[w + 1] : f.texts.length;
            let offset = 0;
            const total = f.widths.slice(f.first[w], to).reduce((a, b) => a + b, 0);
            for (let k = f.first[w]; k < to; k++) {
                owner[k] = {
                    word: w,
                    offset: offset,
                    wordWidth: total,
                    whole: to - f.first[w] === 1
                };
                offset += f.widths[k];
            }
        }
        const out = [];
        root.rows.forEach((row, r) => {
            const left = root.opposite ? root.width - row.width : 0;
            for (let i = 0; i < row.count; i++) {
                const k = row.first + i;
                const o = owner[k];
                out.push({
                    text: f.texts[k],
                    word: o.word,
                    whole: o.whole,
                    offset: o.offset,
                    wordWidth: o.wordWidth,
                    width: f.widths[k],
                    x: left + row.starts[i],
                    y: r * root.rowHeight
                });
            }
        });
        return out;
    }

    property var lettersAt: ({})

    onPixelSizeChanged: root.lettersAt = {}

    function letterX(text: string): var {
        const key = text;
        let found = root.lettersAt[key];
        if (!found) {
            const chars = Array.from(text);
            found = [0];
            for (let i = 1; i <= chars.length; i++)
                found.push(metrics.advanceWidth(chars.slice(0, i).join("")));
            root.lettersAt[key] = found;
        }
        return found;
    }

    function letterWidths(i: int): var {
        const xs = root.letterX(root.words[i].text);
        const out = [];
        for (let k = 1; k < xs.length; k++)
            out.push(xs[k] - xs[k - 1]);
        return out;
    }

    property var motion: []
    property real lastTime: -1

    function step(): void {
        if (!root.moving || root.words.length === 0) {
            if (root.motion.length > 0)
                root.motion = [];
            root.lastTime = -1;
            return;
        }
        const dt = root.lastTime < 0 ? 0 : root.time - root.lastTime;
        root.lastTime = root.time;
        root.motion = Lyrics.motions(root.words, root.time, root.lineEnd, root.motion, dt, i => root.letterWidths(i));
    }

    onTimeChanged: root.step()
    onMovingChanged: root.step()
    onWordsChanged: {
        root.lettersAt = {};
        root.motion = [];
        root.lastTime = -1;
        root.step();
    }

    Follow {
        id: fill

        target: root.lit ? 1 : 0
        speed: root.lit ? Appearance.animation.revealSpeed : Appearance.animation.revealSpeed * 0.35
        epsilon: 0.004
    }

    Repeater {
        model: root.pieces

        delegate: LyricWord {
            id: cell

            required property var modelData

            readonly property var wordMotion: root.motion[cell.modelData.word] ?? null

            piece: cell.modelData
            height: root.rowHeight
            pixelSize: root.pixelSize
            rest: root.rest
            dim: root.dim
            bright: root.bright
            litOpacity: fill.value
            motion: cell.wordMotion && !cell.modelData.whole && cell.wordMotion.letters ? Object.assign({}, cell.wordMotion, {
                letters: null
            }) : cell.wordMotion
            letterX: cell.modelData.whole && cell.wordMotion?.letters ? root.letterX(cell.modelData.text) : []
        }
    }
}
