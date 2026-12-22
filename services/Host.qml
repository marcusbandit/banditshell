pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "host.js" as Logic

Singleton {
    id: root

    readonly property bool guest: Quickshell.env("BANDITSHELL_APP") === "settings"

    readonly property string appId: "banditshell.settings"

    property bool serving: false

    readonly property string path: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/banditshell-shared.json`
    readonly property string session: `${Quickshell.processId}-${Date.now()}`

    property int app: 0
    property var links: ({})

    readonly property bool sharing: root.serving && root.app > 0

    property int shell: 0
    property string attachedTo: ""
    property string greeted: ""
    property int greetings: 0
    property var shared: ({})
    property var asks: []
    property var current: null
    property var held: ({})
    property int round: 0
    property bool leaving: false

    readonly property bool busy: root.current !== null || root.asks.length > 0

    signal refused(string why, string go)
    signal arrived
    signal left

    function join(link: var): void {
        root.links[link.name] = link;
    }

    function ask(name: string, args: var, latest: bool): bool {
        return root.guest && root.send("act", name, {
            args: args ?? []
        }, latest);
    }

    function write(key: string, value: var, service: string): bool {
        root.held[service] = true;
        return root.guest && root.send("write", key, {
            value: value ?? null
        }, true);
    }

    function stranded(): bool {
        if (!root.guest || root.shell)
            return false;
        root.refused("the shell is not running", "");
        return true;
    }

    function send(verb: string, name: string, body: var, latest: bool): bool {
        if (root.stranded())
            return true;
        settle.stop();
        root.held[Logic.serviceOf(name)] = true;
        root.asks = Logic.enqueue(root.asks, {
            verb,
            name,
            body: JSON.stringify(Object.assign({
                app: Quickshell.processId
            }, body)),
            latest
        });
        root.next();
        return true;
    }

    function next(): void {
        if (root.current || !root.asks.length)
            return;
        root.current = root.asks[0];
        root.asks = root.asks.slice(1);
        caller.exec(["timeout", "10", "qs", "ipc", "--pid", String(root.shell), "call", "settings", root.current.verb, root.current.name, root.current.body]);
    }

    function answered(code: int, said: string): void {
        root.current = null;
        if (code !== 0)
            root.refused("the shell did not answer", "");
        else if (said.startsWith("refused: "))
            root.refused(said.slice(9), "");
        if (root.asks.length)
            return root.next();
        settle.restart();
        if (root.leaving)
            root.leave();
    }

    function act(name: string, body: string): string {
        const link = root.links[Logic.serviceOf(name)];
        const what = Logic.actionOf(name);
        if (!link || !link.acts.includes(what))
            return `refused: the shell has nothing called ${name}`;
        const args = Logic.parse(body)?.args;
        if (!Array.isArray(args))
            return `refused: ${name} came without its arguments`;
        const said = link.owner[what](...args);
        return typeof said === "string" && said.startsWith("refused: ") ? said : "";
    }

    function attach(pid: int): string {
        if (!root.serving || pid <= 0)
            return "refused: this shell takes no apps";
        root.app = pid;
        root.arrived();
        root.publishSoon();
        return Logic.greeting(root.session);
    }

    function knows(body: string): bool {
        const pid = Logic.appOf(body);
        return !root.serving || pid === 0 || pid === root.app;
    }

    function meet(body: string): void {
        if (!root.knows(body))
            root.attach(Logic.appOf(body));
    }

    function detach(pid: int): void {
        if (root.app !== pid)
            return;
        root.app = 0;
        root.left();
        root.publish();
    }

    function publishSoon(): void {
        if (root.sharing)
            publisher.restart();
    }

    function present(): bool {
        if (!root.app)
            return false;
        alive.path = "";
        alive.path = `/proc/${root.app}/cmdline`;
        if (alive.text())
            return true;
        root.app = 0;
        root.left();
        return false;
    }

    function publish(): void {
        if (!root.serving)
            return;
        root.present();
        store.path = "";
        store.path = root.path;
        const owner = Logic.parse(store.text());
        if (owner?.session && owner.session !== root.session)
            return;
        root.put();
    }

    function put(): void {
        const values = {};
        if (root.app)
            for (const name of Object.keys(root.links))
                values[name] = root.links[name].values;
        store.setText(JSON.stringify({
            pid: Quickshell.processId,
            session: root.session,
            values
        }) + "\n");
    }

    function take(text: string): void {
        const got = Logic.parse(text);
        if (!got?.session)
            return;
        root.shell = got.pid;
        root.shared = got.values ?? {};
        if (got.session === root.attachedTo || got.session === root.greeted)
            return;
        root.greeted = got.session;
        root.greetings = 0;
        root.greet();
    }

    function greet(): void {
        root.greetings += 1;
        greeter.exec(["timeout", "10", "qs", "ipc", "--pid", String(root.shell), "call", "settings", "attach", String(Quickshell.processId)]);
    }

    function welcomed(code: int, said: string): void {
        if (code === 0 && said === Logic.greeting(root.greeted))
            root.attachedTo = root.greeted;
        else if (root.greetings < (code === 0 ? 40 : 8))
            regreet.restart();
        else if (code !== 0)
            root.shell = 0;
    }

    function rejoin(): void {
        root.leaving = false;
        root.attachedTo = "";
        root.greeted = "";
        watched.reload();
    }

    function leave(): void {
        root.leaving = root.busy;
        if (root.guest && root.shell && !root.leaving)
            Quickshell.execDetached(["timeout", "10", "qs", "ipc", "--pid", String(root.shell), "call", "settings", "detach", String(Quickshell.processId)]);
    }

    onServingChanged: if (root.serving)
        root.put()

    Timer {
        interval: 2000
        repeat: true
        running: root.sharing
        onTriggered: root.present()
    }

    Timer {
        id: publisher

        interval: 40
        onTriggered: root.publish()
    }

    Timer {
        id: settle

        interval: 250
        onTriggered: {
            root.held = ({});
            root.round += 1;
        }
    }

    Process {
        id: caller

        stdout: StdioCollector {
            id: reply
        }

        onExited: code => root.answered(code, reply.text.trim())
    }

    Process {
        id: greeter

        stdout: StdioCollector {
            id: greeting
        }

        onExited: code => root.welcomed(code, greeting.text.trim())
    }

    Timer {
        id: regreet

        interval: 250
        onTriggered: root.greet()
    }

    FileView {
        id: alive

        preload: false
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: store

        path: root.path
        preload: false
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    FileView {
        id: watched

        path: root.guest && !Quickshell.env("BANDITSHELL_PREVIEW") ? root.path : ""
        watchChanges: true
        printErrors: false

        onFileChanged: watched.reload()
        onLoaded: root.take(watched.text())
    }
}
