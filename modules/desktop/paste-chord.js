.pragma library

const KEY_V = 0x56;
const SHIFT = 0x02000000;
const CTRL = 0x04000000;
const IGNORED = 0x20000000 | 0x40000000;

function terminalPaste(key, modifiers) {
    return key === KEY_V && (modifiers & ~IGNORED) === (CTRL | SHIFT);
}
