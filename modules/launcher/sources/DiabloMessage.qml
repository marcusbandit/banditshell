pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic
import "../../../services/diablo-images.js" as Images
import "../../files/markdown.js" as Markdown

Column {
    id: root

    Accessible.role: Accessible.ListItem
    Accessible.name: root.mine ? "You" : root.message.name || "Diablo"

    property var message: ({})
    property real room: 0
    property bool detached: false
    property real textSize: Appearance.font.size.normal
    property color worn: Appearance.colour.text
    property string linkColour: ""

    property var voice: !!root.message.id && Diablo.voiceId === root.message.id ? Diablo.voice : null

    signal asked(Item at, real x, real y)
    signal typed(string text)
    signal reached(Item at, real top, real bottom)
    signal viewed(var files, var file)

    readonly property bool mine: !!root.message.mine
    readonly property var files: Images.ordered(root.message.files ?? [], root.message.text)
    readonly property var pictures: root.files.filter(f => Logic.isImage(f.type)).concat(root.blocks.map(Images.ofBlock).filter((f, i) => root.blocks[i].kind === "image"))
    readonly property bool linked: Images.linked(root.text, links.files).length > 0
    readonly property var blocks: root.message.blocks ?? []
    readonly property string text: root.message.text ?? ""
    readonly property real used: Math.max(quote.visible ? quote.width : 0, sent.visible ? sent.used : 0, root.text ? words.width : 0)

    function follow(link: string): void {
        if (/^(https?|mailto):/i.test(link))
            Quickshell.execDetached(["xdg-open", link]);
    }

    function shown(text: string): string {
        if (root.mine)
            return text;
        return Markdown.tintLinks(Markdown.inert(Markdown.flattenHeadings(text)), root.linkColour);
    }

    width: root.room
    spacing: Appearance.padding.small

    SquircleRect {
        id: quote

        readonly property color tone: root.message.replyTo?.speaker === "Milim" ? Appearance.colour.speakerMilim : root.message.replyTo?.speaker === "You" ? Appearance.colour.textDim : Appearance.colour.speakerDiablo

        visible: !!root.message.replyTo
        width: Math.min(root.room, Math.max(quoteWho.implicitWidth, quoteWhat.implicitWidth) + Appearance.padding.normal * 2)
        height: visible ? quoteWhat.y + quoteWhat.height + Appearance.padding.small : 0
        radius: Appearance.rounding.normal
        cornerPower: 4.2
        color: Qt.alpha(quote.tone, 0.1)

        StyledText {
            id: quoteWho

            x: Appearance.padding.normal
            y: Appearance.padding.small
            text: (root.message.replyTo?.speaker ?? "").toUpperCase()
            font.family: Diablo.family
            font.pixelSize: Appearance.font.size.small
            font.letterSpacing: 0.8
            color: Appearance.blend(Appearance.colour.textDim, quote.tone, 0.7)
        }

        StyledText {
            id: quoteWhat

            x: Appearance.padding.normal
            y: quoteWho.y + quoteWho.height
            width: Math.min(implicitWidth, root.room - Appearance.padding.normal * 2)
            text: root.message.replyTo?.excerpt ?? ""
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.Wrap
            font.family: Diablo.family
            font.pixelSize: Appearance.font.size.small
            color: Appearance.colour.textDim
        }
    }

    DiabloFiles {
        id: sent

        room: root.room
        files: root.files
        onOpened: file => root.viewed(root.pictures, file)
    }

    Item {
        width: words.width
        height: words.height
        visible: root.text !== ""

        TextEdit {
            id: words

            Accessible.role: Accessible.StaticText
            Accessible.name: Logic.wordsOf(root.message, Diablo.voiceCues)

            width: root.mine ? Math.min(Math.ceil(links.across(root.text)) + 2, root.room) : root.room
            text: root.linked ? links.markup(Images.pieces(root.text, links.files)) : root.shown(Logic.drawnWords(root.message, Diablo.voiceCues))
            textFormat: root.linked ? TextEdit.RichText : root.mine ? TextEdit.PlainText : TextEdit.MarkdownText
            wrapMode: TextEdit.Wrap
            readOnly: true
            selectByMouse: true
            font.family: Diablo.family
            font.pixelSize: root.textSize
            renderType: Text.NativeRendering
            color: Appearance.colour.text
            selectionColor: Qt.alpha(root.worn, 0.4)
            selectedTextColor: Appearance.colour.text

            onLinkActivated: link => root.follow(link)
            onTextChanged: links.read()

            Keys.onPressed: event => {
                if (root.linked && words.selectedText && event.matches(StandardKey.Copy)) {
                    Diablo.copy(links.wordsBetween(words.selectionStart, words.selectionEnd));
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape || event.text >= " " && event.text !== "\x7f" && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier))) {
                    words.deselect();
                    root.typed(event.key === Qt.Key_Escape ? "" : event.text);
                    event.accepted = true;
                }
            }

            HoverHandler {
                cursorShape: words.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
            }

            TapHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onTapped: point => {
                    if (!words.selectedText && !links.childAt(point.position.x, point.position.y))
                        root.typed("");
                }
            }

            MultiPointTouchArea {
                anchors.fill: parent
                mouseEnabled: false
                maximumTouchPoints: 1
                onReleased: points => root.follow(words.linkAt(points[0].x, points[0].y))
            }

            DiabloImageLinks {
                id: links

                words: words
                files: root.mine ? root.files.filter(f => Logic.isImage(f.type)) : []
                colour: root.linkColour || Appearance.colour.accent
                onOpened: file => root.viewed(root.pictures, file)
            }
        }

        DiabloFollow {
            anchors.fill: parent
            words: words
            worn: root.worn
            voice: root.voice
            heard: Diablo.places[root.message.id] ?? ""
            cues: Logic.cuesOf(root.message, Diablo.voiceCues)
            onReached: (top, bottom) => root.reached(words, top, bottom)
        }
    }

    Repeater {
        model: root.blocks

        delegate: DiabloBlock {
            required property var modelData
            required property int index

            width: root.room
            textSize: root.textSize
            block: modelData
            detached: root.detached
            worn: root.worn
            onViewed: root.viewed(root.pictures, Images.ofBlock(modelData, index))
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => root.asked(root, point.position.x, point.position.y)
    }
}
