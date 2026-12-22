pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import "../../../services/diablo-images.js" as Images

Item {
    id: root

    required property TextEdit words
    property var files: []
    property color colour: Appearance.colour.accent
    property var spots: []

    signal opened(var file)

    readonly property string blank: `file://${Quickshell.shellDir}/assets/blank.png`
    readonly property real mark: Math.round(root.words.font.pixelSize * 0.9)
    readonly property real gap: Math.round(root.words.font.pixelSize * 0.2)
    readonly property real tall: Math.floor(metrics.ascent)

    function nameWidth(file: var): real {
        return Math.min(Math.ceil(metrics.advanceWidth(file.name)), root.words.font.pixelSize * 14);
    }

    function widthOf(file: var): real {
        return root.mark + root.gap + root.nameWidth(file);
    }

    function markup(parts: var): string {
        return Images.html(parts, root.blank, root.widthOf, root.tall);
    }

    function across(text: string): real {
        return Math.max(...text.split("\n").map(line => Images.pieces(line, root.files).reduce((sum, p) => sum + (p.file ? root.widthOf(p.file) : metrics.advanceWidth(p.text)), 0)));
    }

    function fileFor(key: string): var {
        return root.files.find(f => Images.keyOf(f) === key) ?? null;
    }

    function wordsBetween(from: int, to: int): string {
        const plain = root.words.getText(from, to);
        return Images.written(plain, root.spotsBetween(plain, from, to), root.names());
    }

    function spotsBetween(plain: string, from: int, to: int): var {
        return plain.indexOf(Images.MARK) < 0 ? [] : Images.spots(plain, Images.keysIn(root.words.getFormattedText(from, to)));
    }

    function read(): string {
        const plain = root.words.getText(0, root.words.length);
        root.spots = root.spotsBetween(plain, 0, root.words.length);
        return Images.written(plain, root.spots, root.names());
    }

    function names(): var {
        const names = {};
        root.files.forEach(f => names[Images.keyOf(f)] = f.name);
        return names;
    }

    FontMetrics {
        id: metrics

        font: root.words.font
    }

    Repeater {
        model: root.spots

        delegate: Item {
            id: link

            Accessible.role: Accessible.Link
            Accessible.name: link.file?.name ?? ""
            Accessible.onPressAction: if (link.file)
                root.opened(link.file)

            required property var modelData
            readonly property var file: root.fileFor(link.modelData.key)
            readonly property rect at: {
                root.words.width;
                root.words.height;
                root.words.contentHeight;
                return root.words.positionToRectangle(link.modelData.at);
            }

            visible: !!link.file
            x: link.at.x
            y: link.at.y
            width: link.file ? root.widthOf(link.file) : 0
            height: link.at.height

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "image"
                size: root.mark
                color: root.colour
            }

            Text {
                Accessible.ignored: true

                x: root.mark + root.gap
                width: link.width - x
                text: link.file?.name ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideMiddle
                font.family: root.words.font.family
                font.pixelSize: root.words.font.pixelSize
                font.underline: true
                renderType: Text.NativeRendering
                color: root.colour
            }

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: root.opened(link.file)
            }
        }
    }
}
