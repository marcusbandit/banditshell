.pragma library

function tidy(entries) {
    const shown = [];
    const apart = [];
    let split = false;
    for (const entry of entries) {
        if (!entry)
            continue;
        if (entry.isSeparator) {
            split = shown.length > 0;
            continue;
        }
        if (!String(entry.text ?? "").trim())
            continue;
        shown.push(entry);
        apart.push(split);
        split = false;
    }
    return { shown: shown, apart: apart };
}

function leaves(label) {
    return /^(quit|exit)\b/i.test(String(label ?? "").trim());
}
