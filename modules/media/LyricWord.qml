pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.components

Item {
    id: root

    required property var piece
    property var motion: null
    property int pixelSize: 0
    property real rest: 1
    property real litOpacity: 0
    property color dim
    property color bright

    readonly property real feather: root.pixelSize * 0.45
    readonly property real boost: root.pixelSize > 0 ? Math.max(1, Math.min(1.6, 36 / root.pixelSize)) : 1

    readonly property var packed: {
        const list = root.piece.syllables;
        const scales = list.map((s, i) => root.grown(root.motion?.parts?.[i] ? root.motion.parts[i].scale : root.rest));
        const order = list.map((s, i) => i).sort((a, b) => list[a].x - list[b].x);
        const total = order.reduce((sum, i) => sum + list[i].width * scales[i], 0);
        const xs = [];
        let at = (root.width - total) / 2;
        for (const i of order) {
            xs[i] = at;
            at += list[i].width * scales[i];
        }
        return {
            scales: scales,
            xs: xs
        };
    }

    function grown(scale: real): real {
        return 1 + (scale - 1) * root.boost;
    }

    x: root.piece.x
    y: root.piece.y
    width: root.piece.width

    Repeater {
        model: root.piece.syllables

        delegate: Item {
            id: syllable

            required property var modelData
            required property int index

            readonly property var move: root.motion?.parts?.[syllable.index] ?? null
            readonly property real glow: syllable.move?.glow ?? 0
            readonly property var letters: syllable.move?.letters ?? null
            readonly property real reach: Math.max(0, Math.min(syllable.width, syllable.move ? syllable.move.fill * syllable.width : 0))
            readonly property bool lit: root.litOpacity > 0.004 && syllable.reach > 0

            x: root.packed.xs[syllable.index] ?? syllable.modelData.x
            layer.enabled: syllable.glow > 0.01 && root.litOpacity > 0.004
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.bright
                shadowBlur: 0.45
                blurMax: 12
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
                shadowOpacity: syllable.glow * 0.35 * root.litOpacity
            }
            width: syllable.modelData.width
            height: root.height

            transform: [
                Scale {
                    origin.y: syllable.height / 2
                    xScale: root.packed.scales[syllable.index] ?? 1
                    yScale: root.packed.scales[syllable.index] ?? 1
                },
                Translate {
                    y: syllable.move ? syllable.move.lift * root.pixelSize * root.boost : 0
                }
            ]

            StyledText {
                Accessible.ignored: true

                font.pixelSize: root.pixelSize
                renderType: Text.QtRendering
                visible: !syllable.letters
                text: syllable.modelData.text
                color: root.dim
            }

            Loader {
                active: !syllable.letters && syllable.lit
                width: syllable.width
                height: syllable.height
                opacity: root.litOpacity

                sourceComponent: Item {
                    Item {
                        width: Math.min(syllable.width, syllable.reach + root.feather)
                        height: syllable.height
                        clip: true
                        opacity: 0.45

                        StyledText {
                            Accessible.ignored: true

                            font.pixelSize: root.pixelSize
                            renderType: Text.QtRendering
                            text: syllable.modelData.text
                            color: root.bright
                        }
                    }

                    Item {
                        width: syllable.reach
                        height: syllable.height
                        clip: true

                        StyledText {
                            Accessible.ignored: true

                            font.pixelSize: root.pixelSize
                            renderType: Text.QtRendering
                            text: syllable.modelData.text
                            color: root.bright
                        }
                    }
                }
            }

            Repeater {
                model: syllable.letters ? syllable.letters.length : 0

                delegate: Item {
                    id: letter

                    required property int index

                    readonly property var move: syllable.letters?.[letter.index] ?? null
                    readonly property real glow: letter.move?.glow ?? 0
                    readonly property var at: syllable.modelData.letterX

                    x: (letter.at[letter.index] ?? 0) + (letter.move ? letter.move.shift : 0)
                    width: (letter.at[letter.index + 1] ?? syllable.width) - (letter.at[letter.index] ?? 0)
                    height: syllable.height
                    layer.enabled: letter.glow > 0.01 && root.litOpacity > 0.004
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.bright
                        shadowBlur: 0.6
                        blurMax: 16
                        shadowHorizontalOffset: 0
                        shadowVerticalOffset: 0
                        shadowOpacity: letter.glow * 0.8 * root.litOpacity
                    }

                    transform: [
                        Scale {
                            origin.x: letter.width / 2
                            origin.y: letter.height / 2
                            xScale: letter.move ? letter.move.scale : 1
                            yScale: letter.move ? letter.move.scale : 1
                        },
                        Translate {
                            y: letter.move ? letter.move.lift * root.pixelSize * root.boost : 0
                        }
                    ]

                    StyledText {
                        Accessible.ignored: true

                        font.pixelSize: root.pixelSize
                        renderType: Text.QtRendering
                        text: syllable.modelData.text.charAt(letter.index)
                        color: root.dim
                    }

                    StyledText {
                        Accessible.ignored: true

                        font.pixelSize: root.pixelSize
                        renderType: Text.QtRendering
                        text: syllable.modelData.text.charAt(letter.index)
                        color: root.bright
                        visible: opacity > 0.004
                        opacity: root.litOpacity * (letter.move ? letter.move.fill : 0)
                    }
                }
            }
        }
    }
}
