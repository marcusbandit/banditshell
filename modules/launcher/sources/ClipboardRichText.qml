import QtQuick
import qs.config
import qs.components
import "../../../services/rich-text.js" as Rich
import "../../files/markdown.js" as Markdown

Flickable {
    id: root

    property var entry: null

    readonly property string form: Rich.formOf(root.entry)
    readonly property string link: String(Appearance.colour.accentBright)

    signal followed(string link)

    clip: true
    contentHeight: root.form === "html" ? page.implicitHeight : notes.implicitHeight
    boundsBehavior: Flickable.StopAtBounds

    onEntryChanged: {
        wheel.stop();
        root.contentY = 0;
    }

    WheelStep {
        id: wheel

        flick: root
    }

    component Words: Text {
        id: words

        Accessible.role: Accessible.StaticText
        Accessible.name: words.visible ? root.entry?.text ?? "" : ""

        width: root.width
        wrapMode: Text.Wrap
        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
        renderType: Text.NativeRendering
        color: Appearance.colour.text

        onLinkActivated: link => {
            if (/^(https?|mailto):/i.test(link))
                root.followed(link);
        }

        HoverHandler {
            enabled: words.hoveredLink !== ""
            cursorShape: Qt.PointingHandCursor
        }
    }

    Words {
        id: page

        visible: root.form === "html"
        textFormat: Text.RichText
        text: page.visible ? Rich.styled(root.entry.html, {
            size: Appearance.font.size.small,
            gap: Appearance.padding.normal,
            link: root.link,
            code: String(Appearance.colour.textDim),
            line: String(Appearance.colour.textGhost)
        }) : ""
    }

    Words {
        id: notes

        visible: root.form === "markdown"
        textFormat: Text.MarkdownText
        text: notes.visible ? Markdown.tintLinks(Markdown.inert(Markdown.flattenHeadings(Rich.spaced(Rich.keepBreaks(String(root.entry.text).slice(0, 20000))))), root.link) : ""
    }
}
