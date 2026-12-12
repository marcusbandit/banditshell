pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import "../../files/markdown.js" as Markdown

Column {
    id: root

    property var message: ({})
    property real room: 0
    property bool detached: false
    property real textSize: Appearance.font.size.normal
    property color worn: Appearance.colour.text
    property string linkColour: ""

    signal asked(Item at, real x, real y)

    readonly property bool mine: !!root.message.mine
    readonly property var files: root.message.files ?? []
    readonly property var blocks: root.message.blocks ?? []
    readonly property string text: root.message.text ?? ""
    readonly property real used: Math.max(quote.visible ? quote.width : 0, sent.visible ? sent.used : 0, words.visible ? Math.min(root.room, measure.advanceWidth) : 0)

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
            font.pixelSize: Appearance.font.size.small
            color: Appearance.colour.textDim
        }
    }

    DiabloFiles {
        id: sent

        room: root.room
        files: root.files
    }

    TextMetrics {
        id: measure

        font: words.font
        text: root.mine ? root.text.split("\n").reduce((a, b) => b.length > a.length ? b : a, "") : ""
    }

    Text {
        id: words

        width: root.mine ? Math.min(Math.ceil(measure.advanceWidth) + 1, root.room) : root.room
        visible: root.text !== ""
        text: root.shown(root.text)
        textFormat: root.mine ? Text.PlainText : Text.MarkdownText
        wrapMode: Text.Wrap
        font.family: Appearance.font.family
        font.pixelSize: root.textSize
        lineHeight: 1.15
        renderType: Text.NativeRendering
        color: Appearance.colour.text

        onLinkActivated: link => {
            if (/^(https?|mailto):/i.test(link))
                Quickshell.execDetached(["xdg-open", link]);
        }

        HoverHandler {
            cursorShape: words.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }

    Repeater {
        model: root.blocks

        delegate: DiabloBlock {
            required property var modelData

            width: root.room
            textSize: root.textSize
            block: modelData
            detached: root.detached
            worn: root.worn
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => root.asked(root, point.position.x, point.position.y)
    }
}
