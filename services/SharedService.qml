import QtQuick

QtObject {
    id: root

    required property string name
    required property QtObject owner
    property var acts: []
    property var keys: []

    readonly property var values: {
        if (!Host.sharing)
            return null;
        const out = {};
        for (const key of root.keys)
            out[key] = root.owner[key];
        return out;
    }

    readonly property int round: Host.round

    readonly property var given: Host.guest ? Host.shared[root.name] ?? null : null

    signal taken(var changed)

    function ask(what: string, args: var, latest: bool): bool {
        return Host.guest && Host.ask(`${root.name}.${what}`, args, latest);
    }

    function take(): void {
        if (!root.given || Host.held[root.name])
            return;
        const changed = root.keys.filter(key => root.given[key] !== undefined && JSON.stringify(root.given[key]) !== JSON.stringify(root.owner[key]));
        for (const key of changed)
            root.owner[key] = root.given[key];
        if (changed.length)
            root.taken(changed);
    }

    onValuesChanged: Host.publishSoon()
    onGivenChanged: root.take()
    onRoundChanged: root.take()

    Component.onCompleted: {
        Host.join(root);
        root.take();
    }
}
