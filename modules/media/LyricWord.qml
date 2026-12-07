pragma ComponentBehavior: Bound

import QtQuick
import qs.components

Item {
    id: root

    required property var piece
    property var motion: null
    property var letterX: []
    property int pixelSize: 0
    property real rest: 1
    property real litOpacity: 0
    property color dim
    property color bright

    readonly property var letters: root.motion?.letters ?? null
    readonly property real wordScale: root.motion ? root.motion.scale : root.rest
    readonly property real lift: root.motion ? root.motion.lift * root.pixelSize : 0
    readonly property real litWidth: Math.max(0, Math.min(root.width, (root.motion ? root.motion.fill : 0) * root.piece.wordWidth - root.piece.offset))
    readonly property real feather: root.pixelSize * 0.45

    x: root.piece.x
    y: root.piece.y
    width: root.piece.width

    transform: [
        Scale {
            origin.x: root.width / 2
            origin.y: root.height / 2
            xScale: root.wordScale
            yScale: root.wordScale
        },
        Translate {
            y: root.lift
        }
    ]

    Item {
        anchors.fill: parent
        visible: !root.letters

        StyledText {
            text: root.piece.text
            font.pixelSize: root.pixelSize
            color: root.dim
        }

        Item {
            width: Math.min(root.width, root.litWidth + root.feather)
            height: parent.height
            clip: true
            visible: root.litOpacity > 0.004 && root.litWidth > 0
            opacity: root.litOpacity * 0.45

            StyledText {
                text: root.piece.text
                font.pixelSize: root.pixelSize
                color: root.bright
            }
        }

        Item {
            width: root.litWidth
            height: parent.height
            clip: true
            visible: root.litOpacity > 0.004 && root.litWidth > 0
            opacity: root.litOpacity

            StyledText {
                text: root.piece.text
                font.pixelSize: root.pixelSize
                color: root.bright
            }
        }
    }

    Repeater {
        model: root.letters ? root.letters.length : 0

        delegate: Item {
            id: letter

            required property int index

            readonly property var move: root.letters?.[letter.index] ?? null
            readonly property string glyph: Array.from(root.piece.text)[letter.index] ?? ""
            readonly property real glyphWidth: (root.letterX[letter.index + 1] ?? root.width) - (root.letterX[letter.index] ?? 0)

            x: (root.letterX[letter.index] ?? 0) + (letter.move ? letter.move.shift : 0)
            width: letter.glyphWidth
            height: root.height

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
                text: letter.glyph
                font.pixelSize: root.pixelSize
                color: root.dim
            }

            StyledText {
                text: letter.glyph
                font.pixelSize: root.pixelSize
                color: root.bright
                opacity: root.litOpacity * (letter.move ? letter.move.fill : 0)
            }
        }
    }
}
