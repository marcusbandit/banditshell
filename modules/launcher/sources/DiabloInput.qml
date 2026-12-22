pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import "../../../services/diablo-images.js" as Images

TextEdit {
    id: root

    Accessible.role: Accessible.EditableText
    Accessible.name: "Message"
    Accessible.editable: true
    Accessible.multiLine: true
    Accessible.focusable: true

    property alias files: links.files
    property string words: ""
    property color linkColour: Appearance.colour.accent

    signal opened(var file)

    readonly property bool empty: root.length === 0
    readonly property bool tall: root.words.length > 2000 || root.words.includes("\n")
    readonly property real across: root.tall ? 0 : links.across(root.words + root.preeditText)

    textFormat: TextEdit.RichText
    wrapMode: TextEdit.Wrap
    renderType: Text.NativeRendering
    selectByMouse: true

    onTextChanged: {
        root.words = links.read();
    }

    onFilesChanged: {
        const found = Images.pieces(root.words, root.files).filter(p => p.file).length;
        const keys = root.files.map(Images.keyOf);
        if (found <= links.spots.length && links.spots.every(s => keys.includes(s.key)))
            return;
        const fromEnd = root.length - root.cursorPosition;
        root.show(root.words);
        root.cursorPosition = Math.max(0, root.length - fromEnd);
    }

    function load(words: string): void {
        if (words !== root.words)
            root.show(words);
    }

    function show(words: string): void {
        if (!words) {
            root.text = "";
            return;
        }
        root.text = links.markup(Images.pieces(words, root.files));
        root.cursorPosition = root.length;
    }

    function put(parts: var): void {
        if (root.selectedText)
            root.remove(root.selectionStart, root.selectionEnd);
        const at = root.cursorPosition;
        const before = root.length;
        root.insert(at, links.markup(parts));
        root.cursorPosition = at + root.length - before;
    }

    function putWords(words: string): void {
        if (words)
            root.put(Images.pieces(words, root.files));
    }

    function putImages(files: var): void {
        if (!files.length)
            return;
        const from = root.selectedText ? root.selectionStart : root.cursorPosition;
        const to = root.selectedText ? root.selectionEnd : from;
        const pad = Images.padded(root.getText(from - 1, from), root.getText(to, to + 1));
        const parts = files.reduce((all, f) => all.concat([{ text: all.length ? " " : pad.before, file: null }, { text: "", file: f }]), []);
        root.put(parts.concat([{ text: pad.after, file: null }]));
        if (!pad.after)
            root.cursorPosition += 1;
    }

    function unlink(file: var): bool {
        const key = Images.keyOf(file);
        const found = links.spots.filter(s => s.key === key).reverse();
        found.forEach(s => {
            const spaced = root.getText(s.at + 1, s.at + 2) === " " && (s.at === 0 || /\s/.test(root.getText(s.at - 1, s.at)));
            root.remove(s.at, s.at + (spaced ? 2 : 1));
        });
        return found.length > 0;
    }

    function pasteWords(): void {
        plain.clear();
        plain.paste();
        root.putWords(plain.text);
    }

    function claims(event: var): bool {
        const cut = event.matches(StandardKey.Cut);
        if (!cut && !event.matches(StandardKey.Copy) || !root.selectedText)
            return false;
        Diablo.copy(links.wordsBetween(root.selectionStart, root.selectionEnd));
        if (cut)
            root.remove(root.selectionStart, root.selectionEnd);
        return true;
    }

    TextEdit {
        id: plain

        Accessible.ignored: true

        visible: false
        textFormat: TextEdit.PlainText
    }

    MouseArea {
        Accessible.ignored: true

        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton
        cursorShape: Qt.IBeamCursor
        onClicked: mouse => {
            root.forceActiveFocus();
            root.cursorPosition = root.positionAt(mouse.x, mouse.y);
            Diablo.readSelection(words => root.putWords(words));
        }
    }

    DiabloImageLinks {
        id: links

        words: root
        colour: root.linkColour
        onOpened: file => root.opened(file)
    }
}
