.pragma library

function apps(nodes) {
    const out = [];
    for (const node of nodes) {
        const key = `${node.listening ? "in" : "out"}:${node.binary || node.name}:${node.name}`;
        const same = out.find(a => a.key === key);
        if (same)
            same.nodes.push(node.node);
        else
            out.push({ key: key, name: node.name, binary: node.binary, listening: node.listening, nodes: [node.node] });
    }
    return out.sort((a, b) => Number(a.listening) - Number(b.listening) || a.name.localeCompare(b.name));
}
