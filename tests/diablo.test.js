const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "services/diablo.js"), "utf8").replace(/^\.pragma .*$/m, "");
const D = new Function(`${src}\nreturn { messageOf, readConfig, fallsBack, faceUrl, historyUrl, chatRequest, readLine, failure, readHistory, merge, splitStatus, readSnapshot, freshness, sends, speakerOf, turns, otherSpeaker };`)();

test("messageOf takes what follows the > prefix", () => {
    assert.strictEqual(D.messageOf("> are you there"), "are you there");
    assert.strictEqual(D.messageOf(">ping"), "ping");
    assert.strictEqual(D.messageOf(">"), "");
    assert.strictEqual(D.messageOf("a > b"), null);
});

test("readConfig finds the hub address and token in Diablo's own config", () => {
    const text = 'hub_url = "http://100.64.0.1:8755/"\nhub_token = "abc123"\nmic_device = "x"\n';
    assert.deepStrictEqual(D.readConfig(text), { url: "http://100.64.0.1:8755", token: "abc123", local: false });
    assert.deepStrictEqual(D.readConfig(""), { url: "", token: "", local: false });
    assert.strictEqual(D.readConfig(`${text}\n[local]\nmodel = "m"\n`).local, true);
    assert.strictEqual(D.readConfig('[ local ]  # offline brain\nmodel = "m"\n').local, true);
    assert.strictEqual(D.readConfig('[local.extra]\n').local, false);
    assert.strictEqual(D.faceUrl("http://100.64.0.1:8755"), "http://100.64.0.1:8755/app/icon.svg");
    assert.strictEqual(D.faceUrl(""), "");
});

test("chatRequest streams one line into the hub's main chat", () => {
    const request = D.chatRequest("http://100.64.0.1:8755/", "hi", "c1");
    assert.strictEqual(request.url, "http://100.64.0.1:8755/v1/chat");
    assert.deepStrictEqual(JSON.parse(request.body), { text: "hi", source: "desktop", stream: true, client_id: "c1" });
    assert.strictEqual(D.historyUrl("http://h/", 30), "http://h/v1/sections/diablo/messages?limit=30");
});

test("readLine reads the hub's ndjson turn", () => {
    const done = D.readLine('{"done": {"reply": "Done, sir.", "id": 7, "user_id": 6, "persona": "milim"}}');
    assert.deepStrictEqual(done.reply, { id: "7", asked: "6", text: "Done, sir.", persona: "milim" });
    assert.strictEqual(D.readLine('{"step": "searching"}').step, "searching");
    assert.strictEqual(D.readLine('{"error": {"status": 500, "detail": "the chat failed"}}').error, "the chat failed");
    assert.strictEqual(D.readLine('{"detail": "forbidden"}').other, "forbidden");
    assert.strictEqual(D.readLine("@@status 403").status, 403);
    assert.strictEqual(D.readLine("not json").other, "not json");
});

test("failure names a refused token and a silent hub", () => {
    assert.strictEqual(D.failure(403, ""), "Diablo refused this computer's token");
    assert.strictEqual(D.failure(0, ""), "Diablo's hub did not answer");
    assert.strictEqual(D.failure(500, "boom\n"), "boom");
});

test("readHistory keeps the conversation and names who answered", () => {
    const body = JSON.stringify({ messages: [
        { id: 1, role: "user", text: "hi", ts: "10.5", meta: {} },
        { id: 2, role: "assistant", text: "Hello.", ts: "11", meta: { persona: "milim" } },
        { id: 3, role: "assistant", text: "Sir.", ts: "12", meta: "{}" },
        { id: 4, role: "tool", text: "x", ts: "13" },
        { id: 5, role: "user", text: "  ", ts: "14" }
    ] });
    assert.deepStrictEqual(D.readHistory(body), [
        { id: "1", mine: true, text: "hi", name: "", at: 10500 },
        { id: "2", mine: false, text: "Hello.", name: "Milim", at: 11000 },
        { id: "3", mine: false, text: "Sir.", name: "Diablo", at: 12000 }
    ]);
    assert.deepStrictEqual(D.readHistory("oops"), []);
});

test("merge drops local messages the history already holds", () => {
    const history = [{ id: "1" }, { id: "2" }];
    assert.deepStrictEqual(D.merge(history, [{ id: "2" }, { id: "" }, { id: "9" }]), [{ id: "1" }, { id: "2" }, { id: "" }, { id: "9" }]);
});

test("merge keeps an offline exchange in time order among later hub messages", () => {
    const history = [{ id: "1", at: 100 }, { id: "5", at: 300 }];
    const local = [{ id: "", at: 200 }, { id: "", at: 210 }];
    assert.deepStrictEqual(D.merge(history, local).map(m => m.at), [100, 200, 210, 300]);
});

test("splitStatus cuts curl's status line off", () => {
    assert.deepStrictEqual(D.splitStatus('{"a":1}\n@@status 200\n'), { status: 200, body: '{"a":1}' });
});

test("readLine reads the local core's ndjson turn", () => {
    assert.strictEqual(D.readLine('{"type": "reply_delta", "text": "Hel"}').delta, "Hel");
    assert.strictEqual(D.readLine('{"type": "tool", "detail": "run: ls"}').step, "run: ls");
    assert.strictEqual(D.readLine('{"type": "thinking", "text": "hmm"}').step, "thinking");
    assert.strictEqual(D.readLine('{"type": "error", "message": "model gone"}').error, "model gone");
    assert.strictEqual(D.readLine('{"type": "done"}').finished, true);
});

test("only a silent hub hands the turn to the local brain", () => {
    assert.strictEqual(D.fallsBack(0, "", true), true);
    assert.strictEqual(D.fallsBack(0, "", false), false);
    assert.strictEqual(D.fallsBack(403, "", true), false);
    assert.strictEqual(D.fallsBack(0, "the chat failed", true), false);
});

test("readSnapshot reads when the offline snapshot was made and how much he knows", () => {
    assert.deepStrictEqual(D.readSnapshot('{"made": 1700000000.5, "facts": 12, "prompt": "You are Diablo."}'), { made: 1700000000500, facts: 12 });
    assert.deepStrictEqual(D.readSnapshot('{"made": 1, "prompt": " "}'), { made: 0, facts: 0 });
    assert.deepStrictEqual(D.readSnapshot("not json"), { made: 0, facts: 0 });
});

test("freshness says how old the snapshot is in a few words", () => {
    const now = 1700000000000;
    assert.strictEqual(D.freshness(0, now), "not synced yet");
    assert.strictEqual(D.freshness(now - 30000, now), "synced just now");
    assert.strictEqual(D.freshness(now - 12 * 60000, now), "synced 12 min ago");
    assert.strictEqual(D.freshness(now - 5 * 3600000, now), "synced 5 h ago");
    assert.strictEqual(D.freshness(now - 72 * 3600000, now), "synced 3 days ago");
});

test("sends: Enter sends, Shift+Enter makes a new line", () => {
    assert.strictEqual(D.sends(0x01000004, 0), true);
    assert.strictEqual(D.sends(0x01000005, 0x20000000), true);
    assert.strictEqual(D.sends(0x01000004, 0x02000000), false);
    assert.strictEqual(D.sends(0x41, 0), false);
});

test("each reply wears its speaker's colour, Diablo's when unknown", () => {
    assert.strictEqual(D.speakerOf(" milim"), "Milim");
    assert.strictEqual(D.speakerOf("Diablo"), "Diablo");
    assert.strictEqual(D.speakerOf("someone"), "Diablo");
});

test("replies from one speaker share a card until the speaker changes", () => {
    const lines = [
        { id: "1", mine: true, text: "a" },
        { id: "2", mine: false, name: "Diablo", text: "b" },
        { id: "3", mine: false, name: "Diablo", text: "c" },
        { id: "4", mine: false, name: "Milim", text: "d" },
        { id: "5", mine: true, text: "e" },
        { id: "6", mine: true, text: "f" },
        { id: "7", mine: false, name: "Milim", text: "g" }
    ];
    assert.deepStrictEqual(D.turns(lines).map(t => [t.name, t.lines.join("")]), [["", "a"], ["Diablo", "bc"], ["Milim", "d"], ["", "e"], ["", "f"], ["Milim", "g"]]);
});

test("Tab hands the message box to the other speaker", () => {
    assert.strictEqual(D.otherSpeaker("Diablo"), "Milim");
    assert.strictEqual(D.otherSpeaker("Milim"), "Diablo");
});

test("chatRequest names who the message is for", () => {
    assert.strictEqual(JSON.parse(D.chatRequest("http://h", "hi", "c1", "Milim").body).persona, "milim");
});
