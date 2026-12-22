import QtQuick

Item {
    id: root

    signal caught(string combo)

    readonly property var named: ({
            [Qt.Key_Space]: "space",
            [Qt.Key_Return]: "return",
            [Qt.Key_Enter]: "return",
            [Qt.Key_Tab]: "tab",
            [Qt.Key_Backtab]: "tab",
            [Qt.Key_Backspace]: "backspace",
            [Qt.Key_Delete]: "delete",
            [Qt.Key_Left]: "left",
            [Qt.Key_Right]: "right",
            [Qt.Key_Up]: "up",
            [Qt.Key_Down]: "down",
            [Qt.Key_Home]: "home",
            [Qt.Key_End]: "end",
            [Qt.Key_PageUp]: "page_up",
            [Qt.Key_PageDown]: "page_down",
            [Qt.Key_Print]: "print",
            [Qt.Key_Insert]: "insert",
            [Qt.Key_Escape]: "escape",
            [Qt.Key_BracketLeft]: "bracketleft",
            [Qt.Key_BracketRight]: "bracketright",
            [Qt.Key_Slash]: "slash",
            [Qt.Key_Comma]: "comma",
            [Qt.Key_Period]: "period",
            [Qt.Key_Minus]: "minus",
            [Qt.Key_Equal]: "equal",
            [Qt.Key_QuoteLeft]: "grave"
        })

    readonly property var bare: [Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R]

    function nameOf(event: var): string {
        const k = event.key;
        if (k >= Qt.Key_A && k <= Qt.Key_Z)
            return String.fromCharCode(97 + k - Qt.Key_A);
        if (k >= Qt.Key_0 && k <= Qt.Key_9)
            return String.fromCharCode(48 + k - Qt.Key_0);
        if (k >= Qt.Key_F1 && k <= Qt.Key_F24)
            return `f${k - Qt.Key_F1 + 1}`;
        return root.named[k] ?? (event.text || "").replace(/[\u0000-\u001f\u007f]/g, "").toLowerCase().trim();
    }

    Keys.onPressed: event => {
        if (!root.focus || root.bare.includes(event.key))
            return;
        event.accepted = true;
        const m = event.modifiers;
        const name = event.key === Qt.Key_Escape && m === Qt.NoModifier ? "" : root.nameOf(event);
        root.caught(name ? [m & Qt.MetaModifier ? "super" : "", m & Qt.ControlModifier ? "ctrl" : "", m & Qt.AltModifier ? "alt" : "", m & Qt.ShiftModifier ? "shift" : "", name].filter(Boolean).join(" ") : "");
    }
}
