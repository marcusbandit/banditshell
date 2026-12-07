pragma ComponentBehavior: Bound

import QtQuick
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
            readonly property var letters: syllable.move?.letters ?? null
            readonly property real reach: Math.max(0, Math.min(syllable.width, syllable.move ? syllable.move.fill * syllable.width : 0))
            readonly property bool lit: root.litOpacity > 0.004 && syllable.reach > 0

            x: syllable.modelData.x
            width: syllable.modelData.width
            height: root.height

            transform: [
                Scale {
                    origin.x: syllable.width / 2
                    origin.y: syllable.height / 2
                    xScale: syllable.move ? syllable.move.scale : root.rest
                    yScale: syllable.move ? syllable.move.scale : root.rest
                },
                Translate {
                    y: syllable.move ? syllable.move.lift * root.pixelSize : 0
                }
            ]

            StyledText {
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
                    readonly property var at: syllable.modelData.letterX

                    x: (letter.at[letter.index] ?? 0) + (letter.move ? letter.move.shift : 0)
                    width: (letter.at[letter.index + 1] ?? syllable.width) - (letter.at[letter.index] ?? 0)
                    height: syllable.height

                    transform: [
                        Scale {
                            origin.x: letter.width / 2
                            origin.y: letter.height / 2
                            xScale: letter.move ? letter.move.scale : 1
                            yScale: letter.move ? letter.move.scale : 1
                        },
                        Translate {
                            y: letter.move ? letter.move.lift * root.pixelSize : 0
                        }
                    ]

                    StyledText {
                        font.pixelSize: root.pixelSize
                        renderType: Text.QtRendering
                        text: syllable.modelData.text.charAt(letter.index)
                        color: root.dim
                    }

                    StyledText {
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
