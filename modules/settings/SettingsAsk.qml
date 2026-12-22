pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../../services/assistant.js" as Assisting
import "asking.js" as Asking
import "ask.js" as Ask
import "catalogue.js" as Catalogue

Singleton {
    id: root

    readonly property bool available: Assistant.ready
    readonly property string name: Assistant.agent ? Assistant.agentInfo?.name ?? "AI" : Assistant.modelName || "AI"

    property bool busy: false
    property string asked: ""
    property string answer: ""
    property string raw: ""
    property string trouble: ""
    property QtObject talk: null

    function ask(text: string): void {
        if (root.busy || !root.available || !text)
            return;
        const rows = Assistant.local ? Ask.search(text, 40, null).map(h => h.row) : Catalogue.ROWS;
        const body = Asking.prompt(text, rows, SettingsState);
        const model = Assisting.askModel(Assistant.backend, Assistant.settings.model, Assistant.models, text, 0, false);
        root.asked = text;
        root.answer = "";
        root.raw = "";
        root.trouble = "";
        root.busy = true;
        if (Assistant.agent) {
            root.talk = talking.createObject(root, {
                body,
                environment: {
                    ANTHROPIC_API_KEY: null,
                    PATH: Assistant.agentPath
                },
                command: ["sh", "-c", "mkdir -p -- \"$1\" && cd -- \"$1\" && shift && exec \"$@\"", "sh", Assistant.sessionDir].concat(Assisting.agentCommand(Assistant.backend, model, Asking.SYSTEM, false))
            });
        } else {
            const request = Assisting.chatRequest(Assistant.backend, Assistant.settingsFor(model), Asking.SYSTEM, [
                {
                    role: "user",
                    content: body
                }
            ]);
            const wired = Assistant.wire(request, "stream");
            root.talk = talking.createObject(root, {
                body: request.body,
                environment: wired.environment,
                command: wired.command
            });
        }
        root.talk.running = true;
        limit.restart();
    }

    function take(line: string): void {
        const got = Assisting.readChunk(Assistant.backend, line);
        if (got.error)
            root.trouble = got.error;
        root.raw = got.block ? got.text : root.raw + got.text;
    }

    function finish(): void {
        if (!root.busy)
            return;
        limit.stop();
        root.busy = false;
        root.talk = null;
        const got = root.trouble ? null : Asking.read(Assisting.visibleText(root.raw), SettingsState);
        if (!got) {
            root.answer = "Could not reach AI";
            return;
        }
        const before = got.changes.map(c => ({
                    k: c.key,
                    value: SettingsState.v(c.key)
                }));
        for (const c of got.changes)
            SettingsState.set(c.key, c.value);
        const count = got.changes.length;
        root.answer = Assisting.undash(got.say) || (count ? `${count} changed` : "No matching setting");
        if (count > 1)
            SettingsView.drop(`${count} changed`, "auto_awesome", {
                label: "Undo",
                run: () => SettingsState.putBack(before)
            });
    }

    Timer {
        id: limit

        interval: 60000
        onTriggered: {
            root.trouble = "slow";
            if (root.talk)
                root.talk.running = false;
            root.finish();
        }
    }

    Component {
        id: talking

        Process {
            id: run

            property string body: ""

            stdinEnabled: true
            onStarted: {
                run.write(run.body);
                run.stdinEnabled = false;
            }
            stdout: SplitParser {
                onRead: line => {
                    if (root.talk === run)
                        root.take(line);
                }
            }
            onExited: {
                if (root.talk === run)
                    root.finish();
                run.destroy(2000);
            }
        }
    }
}
