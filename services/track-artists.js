.pragma library

function spotifyIdOf(trackId) {
    const m = /(?:\/com\/spotify\/track\/|spotify:track:)([A-Za-z0-9]+)$/.exec(trackId ?? "");
    return m ? m[1] : "";
}

function fromEmbed(html) {
    const m = /<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/.exec(html ?? "");
    if (!m)
        return [];
    let data = null;
    try {
        data = JSON.parse(m[1]);
    } catch (e) {
        return [];
    }
    const list = data?.props?.pageProps?.state?.data?.entity?.artists;
    if (!Array.isArray(list))
        return [];
    const names = [];
    for (const a of list) {
        const name = String(a?.name ?? "").trim();
        if (name !== "" && !names.includes(name))
            names.push(name);
    }
    return names;
}

function shown(names, single) {
    if (!Array.isArray(names) || names.length < 2)
        return single ?? "";
    if (single && !names.includes(single))
        return single;
    return names.join(", ");
}
