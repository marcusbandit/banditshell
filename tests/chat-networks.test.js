const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "services/chat-networks.js"), "utf8");
const C = new Function(src + "\nreturn { networkOf, relayed, chatOf, pick, windowOf };")();

test("account ids map to the network's app", () => {
    assert.strictEqual(C.networkOf("discordgo").cls, "discord");
    assert.strictEqual(C.networkOf("slackgo.T0EXAMPLE-U0EXAMPLE").cls, "slack");
    assert.strictEqual(C.networkOf("hungryserv"), null);
    assert.strictEqual(C.networkOf(""), null);
});

test("only Beeper notifications are looked up", () => {
    assert.ok(C.relayed({ appName: "Beeper", appIcon: "beepertexts" }));
    assert.ok(!C.relayed({ appName: "Discord" }));
});

test("the chat is the part before the server name", () => {
    assert.strictEqual(C.chatOf("#general • Example Server"), "#general");
    assert.strictEqual(C.chatOf("Alex Example"), "Alex Example");
});

test("the message closest in time wins", () => {
    const rows = [
        { account: "telegram", title: "", time: 1000 },
        { account: "discordgo", title: "Other", time: 30000 }
    ];
    assert.strictEqual(C.pick(rows, { time: 1500, summary: "Alex Example" }).account, "telegram");
});

test("a matching chat title beats a closer message", () => {
    const rows = [
        { account: "discordgo", title: "#general", time: 50000 },
        { account: "whatsapp", title: "", time: 59000 }
    ];
    assert.strictEqual(C.pick(rows, { time: 60000, summary: "#general • Example Server" }).account, "discordgo");
});

test("messages far from the notification never match", () => {
    assert.strictEqual(C.pick([{ account: "signal", title: "", time: 0 }], { time: 600000, summary: "x" }), null);
    assert.strictEqual(C.pick([{ account: "signal", title: "", time: 20000 }], { time: 1000, summary: "x" }), null);
});

test("the window covers every entry", () => {
    assert.deepStrictEqual(C.windowOf([{ time: 200000 }, { time: 300000 }]), { since: 80000, until: 305000 });
    assert.strictEqual(C.windowOf([]), null);
});
