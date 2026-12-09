function call(output, reserve) {
    const r = reserve ?? {};
    const n = v => Math.max(0, Math.round(Number(v) || 0));
    return `hl.monitor({ output = ${JSON.stringify(output)}, reserved = { top = ${n(r.top)}, right = ${n(r.right)}, bottom = ${n(r.bottom)}, left = ${n(r.left)} } })`;
}

if (typeof module !== "undefined")
    module.exports = { call };
