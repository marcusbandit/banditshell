const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const src = fs.readFileSync(path.join(__dirname, "..", "services/diablo.js"), "utf8").replace(/^\.pragma .*$/m, "");
const D = new Function(`${src}\nreturn { cuesOf, wordsOf, drawnWords, voiceParts, messageOf, readConfig, fallsBack, faceUrl, historyUrl, chatRequest, shortHost, sentFrom, readLine, failure, readHistory, merge, splitStatus, readSnapshot, freshness, sends, speakerOf, turns, joined, otherSpeaker, atEnd, recipientOf, addressTo, readUpload, sendable, hasRoom, typeOf, isImage, localPath, uploadUrl, stopRequest, actRequest, answerRequest, linkTo, lastMine, dayLabel, toolText, readEvent, hearWords, spokenOf, unstored, followTurns, readEars, statusOf, modesOf, settingOn, lasted, readVoice, saying, placeWords, wordNow, voiceMessage, placeOf, saidAll, readPlaces, withReply, readRequest, readFailure, readUsage, usageView, logScale, plotLines, exact, ticksThatFit, usageUrl, readUsageChoice, filterLabel, handoff, readHandoff, afterDraft, toggled, monthly, shareText };`)();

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
    const request = D.chatRequest("http://100.64.0.1:8755/", "hi", "c1", "", null, D.sentFrom("lapbox", false));
    assert.strictEqual(request.url, "http://100.64.0.1:8755/v1/chat");
    assert.deepStrictEqual(JSON.parse(request.body), { text: "hi", source: "desktop", client: "launcher", window: "attached", host: "lapbox", stream: true, client_id: "c1" });
    assert.strictEqual(D.historyUrl("http://h/", 30), "http://h/v1/sections/diablo/messages?limit=30");
});

test("a request says which window and computer it left from", () => {
    assert.deepStrictEqual(D.sentFrom("lapbox", true), { source: "desktop", client: "launcher", window: "detached", host: "lapbox" });
    assert.deepStrictEqual(D.sentFrom("", false), { source: "desktop", client: "launcher", window: "attached" });
    assert.strictEqual(D.shortHost("lapbox.example.com\n"), "lapbox");
    assert.strictEqual(D.shortHost(undefined), "");
});

test("readLine reads the hub's ndjson turn", () => {
    const done = D.readLine('{"done": {"reply": "Done, sir.", "id": 7, "user_id": 6, "persona": "milim"}}');
    assert.deepStrictEqual(done.reply, { id: "7", asked: "6", text: "Done, sir.", acted: "", persona: "milim" });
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
    assert.deepStrictEqual(D.readHistory(body).map(m => [m.id, m.mine, m.text, m.name, m.at]), [
        ["1", true, "hi", "", 10500],
        ["2", false, "Hello.", "Milim", 11000],
        ["3", false, "Sir.", "Diablo", 12000]
    ]);
    assert.deepStrictEqual(D.readHistory("oops"), []);
});

test("a reply shows the cues its voice was given only when they are wanted", () => {
    const fish = { engine: "fish", model: "s3-pro", cues: true, text: "x" };
    const [plain, acted, dropped] = D.readHistory(JSON.stringify({ messages: [
        { id: 1, role: "assistant", text: "Hello.", ts: 1 },
        { id: 2, role: "assistant", text: "Off, sir. See [1].", expressive: "[calm] Off, <soft>sir</soft>. See [1].", voice: fish, ts: 2 },
        { id: 3, role: "assistant", text: "Done.", expressive: "[happy] Done.", voice: { engine: "kokoro", model: "k", cues: false, text: "Done." }, ts: 3 }
    ] }));
    assert.strictEqual(D.drawnWords(acted, false), "Off, sir. See [1].");
    assert.strictEqual(D.drawnWords(acted, true), "`[calm]` Off, `<soft>`sir`</soft>`. See [1].");
    assert.strictEqual(D.wordsOf(acted, true), "[calm] Off, <soft>sir</soft>. See [1].");
    assert.strictEqual(D.wordsOf(acted, false), "Off, sir. See [1].");
    assert.deepStrictEqual(D.voiceParts(acted, true), ["Fish s3-pro"]);
    assert.deepStrictEqual(D.voiceParts(dropped, true), ["Kokoro", "Cues not spoken"]);
    assert.deepStrictEqual(D.voiceParts(dropped, false), []);
    assert.strictEqual(D.drawnWords(plain, true), "Hello.");
    assert.deepStrictEqual(D.voiceParts(plain, true), []);
});

test("the spoken word is found between its cues", () => {
    const shown = "[calm] Off, <\u200bsoft>sir<\u200b/soft>.";
    assert.deepStrictEqual(D.placeWords(shown, [{ text: "Off, sir." }], ["[calm]", "<soft>", "</soft>"])[0].map(w => w && shown.slice(w.start, w.end)), ["Off,", "sir"]);
});

test("a cue that repeats a word of the reply is never taken for it", () => {
    const found = (acted, text) => {
        const cues = D.cuesOf({ text: text, acted: acted }, true);
        return D.placeWords(acted, [{ text: text }], cues)[0].map(w => w && [w.start, w.end]);
    };
    assert.deepStrictEqual(found("[happy] Happy to", "Happy to"), [[8, 13], [14, 16]]);
    assert.deepStrictEqual(found("Well[sighing] then well", "Well then well"), [[0, 4], [14, 18], [19, 23]]);
    assert.deepStrictEqual(found("[calm] See [note]", "See [note]"), [[7, 10], [11, 17]]);
});

test("cues that touch each other or code still read as written", () => {
    const drawn = (acted, text) => D.drawnWords({ text: text, acted: acted }, true);
    assert.strictEqual(drawn("[happy][break] Hi", "Hi"), "`[happy][break]` Hi");
    assert.strictEqual(drawn("[calm]<soft>sir</soft> ok", "sir ok"), "`[calm]<soft>`sir`</soft>` ok");
    assert.strictEqual(drawn("Run <soft>`ls`</soft> now", "Run `ls` now"), "Run <soft>`ls`</soft> now");
    assert.strictEqual(drawn("[calm] ```bash\nls\n```", "```bash\nls\n```"), "`[calm]`\n\n```bash\nls\n```");
    assert.strictEqual(drawn("[calm] 1. One\n2. Two", "1. One\n2. Two"), "`[calm]`\n\n1. One\n2. Two");
});

test("a voice that arrives late does not rebuild the reply", () => {
    const said = voice => D.turns([{ id: "2", at: 1, text: "Done.", spokenBy: voice }], 0)[0].stamp;
    assert.strictEqual(said(null), said({ name: "Fish s3-pro", cues: true }));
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
    assert.deepStrictEqual(D.turns(lines).map((t, i, all) => [t.name, t.message.text, D.joined(all, i)]), [["", "a", false], ["Diablo", "b", false], ["Diablo", "c", true], ["Milim", "d", false], ["", "e", false], ["", "f", false], ["Milim", "g", false]]);
});

test("Tab hands the message box to the other speaker", () => {
    assert.strictEqual(D.otherSpeaker("Diablo"), "Milim");
    assert.strictEqual(D.otherSpeaker("Milim"), "Diablo");
});

test("chatRequest names who the message is for", () => {
    assert.strictEqual(JSON.parse(D.chatRequest("http://h", "hi", "c1", "Milim").body).persona, "milim");
});

test("readHistory keeps attached files, the line replied to, and drops replaced lines", () => {
    const body = JSON.stringify({ messages: [
        { id: 1, role: "user", text: "What do you make of this?", ts: "10", meta: { attachments: [{ id: "f1", name: "shot.png", size: 9, media_type: "image/png" }], reply_to: { id: 7, speaker: "milim", excerpt: "Dinner?" } } },
        { id: 2, role: "assistant", text: "Old.", ts: "11", meta: { superseded_by: 3 } },
        { id: 3, role: "assistant", text: "New.", ts: "12", meta: { objects: [{ kind: "actions", items: [] }, { kind: "html" }] } }
    ] });
    const got = D.readHistory(body);
    assert.deepStrictEqual(got.map(m => m.id), ["1", "3"]);
    assert.strictEqual(got[0].text, "", "the hub's stand-in words for a picture alone stay hidden");
    assert.deepStrictEqual(got[0].files, [{ id: "f1", name: "shot.png", size: 9, type: "image/png", path: "" }]);
    assert.deepStrictEqual(got[0].replyTo, { id: "7", speaker: "Milim", excerpt: "Dinner?" });
    assert.deepStrictEqual(got[1].blocks.map(b => b.kind), ["actions"]);
});

test("chatRequest carries files, a reply, an edit or an answer again", () => {
    const body = JSON.parse(D.chatRequest("http://h", "", "c1", "", { attachments: ["a", "b"], replyTo: "7", edits: "9" }).body);
    assert.deepStrictEqual([body.attachments, body.reply_to, body.edits, body.regenerates], [["a", "b"], 7, 9, undefined]);
    assert.strictEqual(JSON.parse(D.chatRequest("http://h", "", "c1", "", { regenerates: "4" }).body).regenerates, 4);
});

test("readUpload reads the hub's answer to an upload", () => {
    assert.deepStrictEqual(D.readUpload('{"id":"abc","name":"a.png","size":3,"media_type":"image/png"}\n@@status 200\n'), { state: "ready", id: "abc", size: 3, type: "image/png" });
    assert.strictEqual(D.readUpload("too big\n@@status 413\n").state, "big");
    assert.strictEqual(D.readUpload("\n@@status 400\n").state, "empty");
    assert.strictEqual(D.readUpload("\n@@status 000\n").state, "failed");
    assert.strictEqual(D.sendable([{ state: "ready" }, { state: "uploading" }]), false);
    assert.strictEqual(D.sendable([]), true);
    assert.strictEqual(D.hasRoom(new Array(7).fill({})), true);
    assert.strictEqual(D.hasRoom(new Array(8).fill({})), false);
});

test("files get a type from their name and a path from a dropped url", () => {
    assert.strictEqual(D.typeOf("A.JPG"), "image/jpeg");
    assert.strictEqual(D.typeOf("notes"), "application/octet-stream");
    assert.strictEqual(D.isImage("image/webp"), true);
    assert.strictEqual(D.isImage("application/pdf"), false);
    assert.strictEqual(D.localPath("file:///tmp/a%20b.png"), "/tmp/a b.png");
    assert.strictEqual(D.localPath("https://example.com/x"), "");
    assert.strictEqual(D.uploadUrl("http://h/", "a b.png"), "http://h/v1/files?name=a%20b.png");
});

test("stop, act and answer go to the hub's own endpoints", () => {
    assert.deepStrictEqual([D.stopRequest("http://h").url, JSON.parse(D.stopRequest("http://h").body)], ["http://h/v1/turns/stop", { section: "diablo" }]);
    assert.deepStrictEqual(JSON.parse(D.actRequest("http://h", { module: "lights", action: "dim" }).body), { args: {}, module: "lights", action: "dim", section: "diablo" });
    assert.deepStrictEqual([D.answerRequest("http://h", "q1", 2).url, JSON.parse(D.answerRequest("http://h", "q1", 2, D.sentFrom("lapbox", true)).body)], ["http://h/v1/questions/q1/answer", { choices: [2], source: "desktop", client: "launcher", window: "detached", host: "lapbox" }]);
});

test("a reply link quotes a short excerpt, and the last own line is the one to edit", () => {
    assert.deepStrictEqual(D.linkTo({ id: 4, mine: false, name: "Milim", text: "a\n b" }), { id: "4", speaker: "Milim", excerpt: "a b" });
    assert.strictEqual(D.linkTo({ id: 1, mine: true, text: "x".repeat(200) }).excerpt.length, 160);
    assert.strictEqual(D.lastMine([{ id: "1", mine: true }, { id: "2", mine: false }, { id: "", mine: true }]).id, "1");
});

test("turns start a new card and a day label on a new day", () => {
    const now = new Date(2026, 11, 10, 12).getTime();
    const at = (d, h) => new Date(2026, 11, d, h).getTime();
    const got = D.turns([
        { id: "1", mine: false, name: "Diablo", text: "a", at: at(9, 9) },
        { id: "2", mine: false, name: "Diablo", text: "b", at: at(10, 9) },
        { id: "3", mine: false, name: "Diablo", text: "c", at: at(10, 10) }
    ], now);
    assert.deepStrictEqual(got.map((t, i) => [t.day, D.joined(got, i)]), [["Yesterday", false], ["Today", false], ["", true]]);
    assert.strictEqual(D.dayLabel(at(4, 9), now), "Friday");
    assert.strictEqual(D.dayLabel(new Date(2025, 0, 3).getTime(), now), "3 January 2025");
});

test("toolText says a hub step the way the orb does", () => {
    assert.strictEqual(D.toolText("checking mail"), "Reading your mail");
    assert.strictEqual(D.toolText("searching the web"), "Searching the web");
    assert.strictEqual(D.toolText("on examplebox"), "Working on examplebox");
    assert.strictEqual(D.toolText("the camera"), "Checking the camera");
    assert.strictEqual(D.toolText("thinking"), "");
});

test("readEvent keeps only the events the chat follows", () => {
    assert.strictEqual(D.readEvent('data: {"kind": "busy", "turns": [], "at": 5}').at, 5);
    assert.strictEqual(D.readEvent('\ndata: {"kind": "busy", "turns": [], "at": 6}').at, 6);
    assert.strictEqual(D.readEvent('data: {"kind": "voiced", "section": "diablo", "id": 2}').kind, "voiced");
    assert.strictEqual(D.readEvent('data: {"kind": "task"}'), null);
    assert.strictEqual(D.readEvent(": ping"), null);
    assert.strictEqual(D.readEvent("data: {broken"), null);
});

test("followTurns times each step from when its words changed", () => {
    const first = D.followTurns([], { turns: [{ id: 1, conv: "a", words: "thinking", since: 10 }] }, 12000);
    assert.strictEqual(first[0].since, 10000);
    const same = D.followTurns(first, { turns: [{ id: 1, conv: "a", words: "thinking", since: 10 }] }, 15000);
    assert.strictEqual(same[0].since, 10000);
    const tool = D.followTurns(same, { turns: [{ id: 1, conv: "a", words: "checking mail", since: 10 }] }, 20000);
    assert.strictEqual(tool[0].since, 20000);
    assert.deepStrictEqual(D.followTurns(tool, { turns: [] }, 30000), []);
});

const OWN = { pending: [], addressed: "Diablo" };
const ears = (state, more) => D.readEars(JSON.stringify(Object.assign({ state: state, persona: "milim", at: 3 }, more)));
const hub = turns => D.followTurns([], { turns: turns.map((t, i) => Object.assign({ id: i, conv: "main", origin: "spoken aloud at his desk", since: i + 1 }, t)) }, 9000);
const brief = status => status.map(s => [s.who, s.state, s.tool].filter(Boolean).join("|"));

test("a turn waiting behind the same speaker's does not take the line", () => {
    const turns = hub([{ words: "reading files", persona: "diablo" }, { words: "thinking", persona: "diablo" }]);
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), turns, OWN)), ["Diablo|working|Reading files", "Milim|asleep"]);
});

test("both speakers always have a state", () => {
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), [], OWN)), ["Diablo|asleep", "Milim|asleep"]);
    assert.deepStrictEqual(brief(D.statusOf(ears("waking"), [], OWN)), ["Diablo|asleep", "Milim|listening"]);
    assert.deepStrictEqual(brief(D.statusOf(ears("deaf"), [], OWN)), ["Diablo|deaf", "Milim|deaf"]);
    assert.deepStrictEqual(brief(D.statusOf(null, [], OWN)), ["Diablo|idle", "Milim|idle"]);
    assert.strictEqual(D.readEars("{half"), null);
});

test("the one you are not talking to works in the background", () => {
    const turns = hub([{ words: "editing files", persona: "diablo" }, { words: "checking mail", persona: "milim" }]);
    assert.deepStrictEqual(brief(D.statusOf(ears("thinking"), turns, OWN)), ["Diablo|working in the background|Editing files", "Milim|thinking|Reading your mail"]);
    const watcher = hub([{ words: "thinking", persona: "diablo", origin: "a T3 watcher" }]);
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), watcher, OWN)), ["Diablo|working in the background", "Milim|asleep"]);
});

test("a hub that names no persona gives the turn to whoever the ears hold", () => {
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), hub([{ words: "thinking" }]), OWN)), ["Diablo|asleep", "Milim|thinking"]);
});

test("the launcher's own message shows on who it was sent to", () => {
    const own = { pending: [{ who: "Diablo", step: "offline", since: 1 }], addressed: "Milim" };
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), [], own)), ["Diablo|thinking", "Milim|asleep"]);
});

test("lines to both are waited on at once", () => {
    const own = { pending: [{ who: "Diablo", step: "checking mail", since: 1 }, { who: "Milim", step: "", since: 2 }], addressed: "Milim" };
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), [], own)), ["Diablo|working|Reading your mail", "Milim|thinking"]);
});

test("a reply lands beside the line it answers, whichever came back first", () => {
    const sent = [{ mine: true, id: "", clientId: "a" }, { mine: true, id: "", clientId: "b" }];
    const got = D.withReply(sent, "a", "7", { id: "8", mine: false });
    assert.deepStrictEqual(got.map(m => m.id), ["7", "", "8"]);
});

const LONG_REPLY = "Is the lamp by the door off now? The oven is hot. Is the lamp by the door off now? Yes, all of it.";

test("the mark sits on the last word heard, also where a sentence comes twice", () => {
    const at = heard => {
        const spot = D.placeOf(LONG_REPLY, heard);
        return spot ? [LONG_REPLY.slice(spot.start, spot.end), spot.start] : null;
    };
    assert.deepStrictEqual(at("hot. Is the lamp"), ["lamp", LONG_REPLY.lastIndexOf("lamp")]);
    assert.deepStrictEqual(at("Is the lamp"), ["lamp", LONG_REPLY.indexOf("lamp")]);
    assert.strictEqual(at("nothing like that"), null);
    assert.strictEqual(D.saidAll(LONG_REPLY, D.placeOf(LONG_REPLY, "hot. Is the lamp")), false);
    assert.strictEqual(D.saidAll(LONG_REPLY, D.placeOf(LONG_REPLY, "Yes, all of it.")), true);
    const cued = "[softly] The lamp [short pause] is off. [laughs warmly]";
    const cues = ["[softly]", "[short pause]", "[laughs warmly]"];
    const spot = D.placeOf(cued, "The lamp is", cues);
    assert.strictEqual(cued.slice(spot.start, spot.end), "is");
    assert.strictEqual(D.saidAll(cued, D.placeOf(cued, "lamp is off", cues), cues), true);
});

test("a sum-up said in place of the rest never moves the mark", () => {
    const lines = [{ text: "Is the lamp by the door off now?" }, { text: "That ran long, sir, the gist is that all was fine" }, { text: "The oven is hot." }];
    const spots = D.placeWords(LONG_REPLY, lines);
    assert.ok(spots[1].every(s => s === null));
    assert.strictEqual(spots[2][1].start, LONG_REPLY.indexOf("oven"));
});

test("readPlaces keeps only the replies that stopped part way", () => {
    const body = JSON.stringify({ messages: [{ id: 1, role: "assistant", meta: { voice_place: { text: "so far" } } }, { id: 2, role: "assistant", meta: {} }, { id: 3, role: "user", meta: { voice_place: { text: "no" } } }] });
    assert.deepStrictEqual(D.readPlaces(body), { 1: "so far" });
});

test("until the hub picks, either one may be at work", () => {
    const own = { pending: [{ who: "", step: "", since: 1 }], addressed: "Diablo" };
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), [], own)), ["Diablo|thinking", "Milim|thinking"]);
});

test("an unnamed turn belongs to the one the launcher is waiting on", () => {
    const own = { pending: [{ who: "Diablo", step: "", since: 1 }], addressed: "Milim" };
    assert.deepStrictEqual(brief(D.statusOf(ears("asleep"), hub([{ words: "checking mail" }]), own)), ["Diablo|working|Reading your mail", "Milim|asleep"]);
});

test("modesOf names every mode that is on, normal when none is", () => {
    const names = modes => modes.map(m => m.label);
    assert.deepStrictEqual(names(D.modesOf(null, false)), ["Normal mode"]);
    assert.deepStrictEqual(names(D.modesOf(ears("listening", { loop: true }), true)), ["Coach mode", "Speech control"]);
    assert.strictEqual(D.settingOn('{"key": "japanese.coach", "value": "on"}'), true);
    assert.strictEqual(D.settingOn('{"key": "japanese.coach", "value": null}'), false);
});

test("lasted counts in seconds, minutes and hours", () => {
    assert.deepStrictEqual([0, 900, 40000, 180000, 3900000].map(ms => D.lasted(1, 1 + ms)), ["", "", "40 s", "3 min", "1 h 5 min"]);
});

test("his words grow in one bubble until the same line is in the chat", () => {
    const said = (text, more) => Object.assign({ kind: "live_words", id: "ears-1", text: text, section: "diablo", state: "live", ttl_s: 6 }, more);
    const event = D.readEvent(`data: ${JSON.stringify(said("turn on"))}`);
    let words = D.hearWords([], event, 1000);
    assert.deepStrictEqual(words, [{ id: "ears-1", text: "turn on", until: 7000 }]);
    words = D.hearWords(words, said("Turn on the lamp.", { state: "final", ttl_s: 20 }), 2000);
    assert.deepStrictEqual(words, [{ id: "ears-1", text: "Turn on the lamp.", until: 22000 }]);
    assert.deepStrictEqual(D.spokenOf(words, [{ clientId: "ears-0" }, { clientId: "" }]), words);
    const stored = D.readHistory(JSON.stringify({ messages: [{ id: 4, role: "user", text: "Turn on the lamp.", ts: 1, meta: { client_id: "ears-1" } }] }));
    assert.deepStrictEqual(D.spokenOf(words, stored), []);
    assert.deepStrictEqual(D.hearWords(words, said("", { id: "ears-9", state: "gone" }), 2500), words);
    assert.strictEqual(D.hearWords(words, said("水を", { id: "ears-9", section: "practice" }), 2500), words);
    const two = D.hearWords(words, said("and the fan", { id: "ears-2" }), 3000);
    assert.deepStrictEqual(two.map(w => w.id), ["ears-1", "ears-2"]);
    assert.deepStrictEqual(D.hearWords(two, said("", { id: "ears-2", state: "gone" }), 3100), words);
});

test("a typed line gives way to its stored copy while the reply is still on its way", () => {
    const stored = [{ id: "42", clientId: "banditshell-1", at: 5 }];
    assert.deepStrictEqual(D.merge(stored, [{ id: "", clientId: "banditshell-1", at: 4 }]), stored);
    assert.strictEqual(D.unstored([{ id: "", clientId: "banditshell-2" }, { id: "" }], stored).length, 2);
});

test("the chat follows new messages only from its end", () => {
    assert.strictEqual(D.atEnd(800, 800), true);
    assert.strictEqual(D.atEnd(798.5, 800), true);
    assert.strictEqual(D.atEnd(700, 800), false);
    assert.strictEqual(D.atEnd(0, 0), true);
});

test("a message to Milim is certain, one to Diablo may still go to either", () => {
    assert.strictEqual(D.recipientOf("what is for dinner", "Milim", false), "Milim");
    assert.strictEqual(D.recipientOf("what is for dinner", "Diablo", false), "");
});

test("a name that opens the message decides, however it is spelled", () => {
    ["Diablo, the build?", "hey diablo is it done", '"Diabolo: go'].forEach(t => assert.strictEqual(D.recipientOf(t, "Milim", false), "Diablo", t));
    ["Milim, lights off", "ok Melim dim it", "Mellim?"].forEach(t => assert.strictEqual(D.recipientOf(t, "Diablo", false), "Milim", t));
    ["ask Milim about it", "mellem os", "diabloesque"].forEach(t => assert.strictEqual(D.recipientOf(t, "Diablo", false), "", t));
});

test("offline only Diablo answers", () => {
    assert.strictEqual(D.recipientOf("Milim, lights off", "Milim", true), "Diablo");
});

test("choosing who to write to keeps the words and swaps the name", () => {
    assert.strictEqual(D.addressTo("lights off", "Diablo"), "Diablo, lights off");
    assert.strictEqual(D.addressTo("Hey Milim, lights off", "Diablo"), "Diablo, lights off");
    assert.strictEqual(D.addressTo("Milim and Diablo disagree", "Diablo"), "Diablo, Milim and Diablo disagree");
    assert.strictEqual(D.addressTo("Diablo's voice is too loud", "Milim"), "Milim, Diablo's voice is too loud");
    assert.strictEqual(D.addressTo("Milim, Diablo's voice is too loud", ""), "Diablo's voice is too loud");
    assert.strictEqual(D.addressTo("Diablo, lights off", "Milim"), "lights off");
    assert.strictEqual(D.addressTo("ask Milim", ""), "ask Milim");
    assert.strictEqual(D.addressTo("Diablo.qml crashes on start", "Milim"), "Milim, Diablo.qml crashes on start");
    assert.strictEqual(D.addressTo("Milim, Diablo.qml crashes on start", "Diablo"), "Diablo, Diablo.qml crashes on start");
    assert.strictEqual(D.addressTo('"Milim, go" was ignored', "Diablo"), 'Diablo, "Milim, go" was ignored');
});

test("the hub's word on who took a message is read and kept", () => {
    assert.strictEqual(D.readLine('{"persona": "milim", "voice": {"id": "v"}}').persona, "milim");
    const got = D.readHistory(JSON.stringify({ messages: [
        { id: 1, role: "user", text: "Lights off.", ts: 1, meta: { persona: "milim" } },
        { id: 2, role: "user", text: "Hello.", ts: 2, meta: {} },
        { id: 3, role: "assistant", text: "Done.", ts: 3, meta: { persona: "milim" } }
    ] }));
    assert.deepStrictEqual(got.map(m => m.to), ["Milim", "", ""]);
});

test("a line says how and where it was sent", () => {
    const origin = {
        client: "launcher", device: "deskbox", kind: "desktop", input: "typed",
        rows: [{ label: "Device", value: "deskbox" }, { label: "Client", value: "Launcher" }, { label: "Input", value: "Typed" }],
        attached: [{ kind: "lock", label: "Screen lock", value: "Unlocked" }]
    };
    const body = JSON.stringify({ messages: [
        { id: 1, role: "user", text: "Hello", ts: 1, source: "desktop", meta: { origin } },
        { id: 2, role: "assistant", text: "Evening", ts: 2, source: "voice", aloud: "all", meta: { steps: [{ tool: "his tools" }, { tool: "his tools" }, { tool: "lights" }] } },
        { id: 3, role: "user", text: "Old line", ts: 3, source: "telegram", meta: {} },
        { id: 4, role: "user", text: "Older line", ts: 4, meta: {} }
    ] });
    const got = D.readHistory(body).map(m => m.origin);
    assert.deepStrictEqual(got[0].parts, ["Typed", "Launcher", "deskbox"]);
    assert.deepStrictEqual(got[0].rows[3], { label: "Screen lock", value: "Unlocked" });
    assert.deepStrictEqual(got[1], { icon: "record_voice_over", parts: ["Spoken"], rows: [{ label: "Tools", value: "his tools, lights" }] });
    assert.deepStrictEqual(got[2].parts, ["Telegram"]);
    assert.strictEqual(got[3], null);
});

test("a reply is called spoken only for what was played", () => {
    const reply = (aloud, source) => ({ id: 1, role: "assistant", text: "Evening", ts: 1, source: source || "voice", aloud, meta: {} });
    const label = message => {
        const origin = D.readHistory(JSON.stringify({ messages: [message] }))[0].origin;
        return `${origin.icon} ${origin.parts}`;
    };
    assert.deepStrictEqual(["all", "part", "short", "cut", "none", null, undefined, "loud"].map(a => label(reply(a))), [
        "record_voice_over Spoken", "record_voice_over Partly spoken", "record_voice_over Summary spoken",
        "record_voice_over Cut off", "voice_over_off Not spoken", "forum Voice", "forum Voice", "forum Voice"
    ]);
    assert.strictEqual(label(reply("cut", "telegram")), "send Telegram,Cut off");
    assert.strictEqual(label(reply(null, "desktop")), "keyboard Written");
    assert.strictEqual(label({ id: 1, role: "user", text: "Evening", ts: 1, source: "voice", meta: {} }), "mic Spoken");
});

test("a reply nobody heard names no voice", () => {
    const voice = { engine: "fish", model: "s3-pro", cues: true };
    const by = aloud => D.readHistory(JSON.stringify({ messages: [{ id: 1, role: "assistant", text: "Evening", ts: 1, source: "voice", aloud, voice, meta: {} }] }))[0].spokenBy;
    assert.ok(by("cut"));
    assert.strictEqual(by("none"), null);
});

test("the word being said is found in the message as it is shown", () => {
    const voice = D.readVoice(JSON.stringify({ cards: [{
        id: "c", kind: "reply", voiced: true, persona: "diablo", spoken: "speaking", lines: ["The report is done."],
        said: [{ text: "The report is done.", at: 100, words: [[0, 0.2], [0.2, 0.6], [0.6, 0.8], [0.8, 1.2]] }]
    }] }));
    const plain = "List\nThe “report” is done. Next.";
    const spots = D.placeWords(plain, voice.lines)[0].map(w => plain.slice(w.start, w.end));
    assert.deepStrictEqual(spots, ["The", "“report”", "is", "done."]);
    assert.strictEqual(D.wordNow(voice.lines, 99, 0), null);
    assert.deepStrictEqual(D.wordNow(voice.lines, 100.3, 0), { line: 0, word: 1 });
    assert.strictEqual(D.wordNow(voice.lines, 100.3, 100.1), null);
    assert.strictEqual(D.wordNow(voice.lines, 102, 0), null);
    assert.strictEqual(D.saying(voice, 101), true);
    assert.strictEqual(D.saying(voice, 200), false);
});

test("what he says aloud is matched to its message, or to none", () => {
    const voice = { message: "", who: "Diablo", lines: [{ text: "The report is done.", at: 1, words: [] }] };
    const messages = [
        { id: "1", mine: false, name: "Diablo", text: "The report is done. Anything else?" },
        { id: "2", mine: false, name: "Milim", text: "The report is done." },
        { id: "3", mine: false, name: "Diablo", text: "Good evening." }
    ];
    assert.strictEqual(D.voiceMessage(voice, messages), "1");
    assert.strictEqual(D.voiceMessage(voice, messages.slice(1)), "");
    assert.strictEqual(D.voiceMessage(Object.assign({}, voice, { message: "9" }), messages), "9");
});

test("reading aloud asks his own voice and says why it could not", () => {
    const request = D.readRequest({ id: "7", name: "Milim", text: "Hi." });
    assert.strictEqual(request.url, "http://127.0.0.1:8758/v1/ears/read");
    assert.deepStrictEqual(JSON.parse(request.body), { text: "Hi.", persona: "milim", message: "7" });
    assert.strictEqual(D.readFailure('{"ok":true}\n@@status 200\n'), "");
    assert.strictEqual(D.readFailure('{"why":"he is busy (listening)"}\n@@status 409\n'), "He is busy");
    assert.strictEqual(D.readFailure("\n@@status 000\n"), "Voice is offline");
});

const span = (calls, units, cost, tokens = 0, unpriced = 0) => ({ calls, units, cost, tokens_in: tokens, tokens_out: 0, unpriced });
const USAGE = JSON.stringify({ generated: 1000, days: 7, services: [
    { id: "claude", name: "Claude Code", unit: "tokens", status: "ok", cost_kind: "api value", plan_month: 90, window: span(90, 2e7, 30, 2e6),
        limits: [{ label: "This week", used: 24, max: 100, unit: "percent", fraction: 0.24, resets_at: 1000 + 86400 * 3 }],
        history: [{ day: "2026-12-11", cost: 10, tokens: 5e5 }, { day: "2026-12-12", cost: 20, tokens: 15e5 }],
        models: [{ model: "opus", calls: 90, cost: 30, tokens: 2e6 }] },
    { id: "fish", name: "Fish Audio", unit: "bytes", status: "ok", cost_kind: "estimate", window: span(40, 3e4, 6),
        limits: [{ label: "Credit used", used: 5, max: 20, unit: "usd", fraction: 0.25, resets_at: null, renews: true }],
        history: [{ day: "2026-12-11", cost: null, tokens: 0 }, { day: "2026-12-12", cost: 6, tokens: 0 }], models: [{ model: "s2", calls: 40, cost: null, tokens: 0 }] },
    { id: "openrouter", name: "OpenRouter", unit: "calls", status: "ok", cost_kind: "provider", provider: { today: 1, week: 4, month: 9, total: 12 }, window: span(50, 50, null, 1000, 50),
        balance: { value: 9.5, unit: "usd" }, limits: [], history: [], models: [] },
    { id: "groq", name: "Groq", unit: "seconds", status: "ok", cost_kind: "estimate", window: span(0, 0, null), limits: [], history: [], models: [] }
] });

test("usage lists only what is used and takes each cost over the chosen days", () => {
    const got = D.readUsage(USAGE, 7);
    assert.deepStrictEqual(got.services.map(s => [s.id, s.cost, s.tokens]), [["claude", null, 2e6], ["fish", 6, 0], ["openrouter", 4, 1000]]);
    assert.strictEqual(D.readUsage(USAGE, 90).services[2].cost, 9);
    const routed = window => {
        const counted = JSON.parse(USAGE);
        counted.services[2].window = window;
        return [1, 7, 90].map(days => D.readUsage(JSON.stringify(counted), days).services[2].cost);
    };
    assert.deepStrictEqual(routed(span(50, 50, 5)), [5, 5, 5]);
    assert.deepStrictEqual(routed(span(50, 50, 5, 0, 3)), [5, 5, 9]);
    assert.deepStrictEqual(routed(span(50, 50, 0.1, 0, 3)), [1, 4, 9]);
    assert.deepStrictEqual(got.services[0].limits, [{ label: "This week", share: 0.76, resetsAt: new Date((1000 + 86400 * 3) * 1000).toISOString(), durationMins: 10080, left: "" }]);
    assert.strictEqual(got.services[1].limits[0].left, "$15.00");
    assert.strictEqual(got.services[2].balance, "$9.50");
    assert.strictEqual(D.readUsage("nope", 7), null);
    assert.strictEqual(D.usageUrl("http://hub/", 30), "http://hub/v1/usage?days=30");
});

test("the usage page totals what is shown and never bills the plan's API value", () => {
    const all = D.usageView(D.readUsage(USAGE, 7), [], "cost");
    assert.deepStrictEqual([all.total, all.plan, all.calls], [10, 90, 180]);
    assert.deepStrictEqual(all.chart.points.map(p => [p.x, p.name, p.total]), [[0, "Fri 11", 0], [1, "Today", 6]]);
    assert.strictEqual(all.chart.peak, 6);
    assert.deepStrictEqual(all.models.map(m => [m.name, m.cost]), [["s2", 6], ["Not split by model", 4]]);
    const less = D.usageView(D.readUsage(USAGE, 7), ["claude"], "cost");
    assert.deepStrictEqual([less.total, less.plan, less.services.map(s => s.id)], [10, 0, ["fish", "openrouter"]]);
    const tokens = D.usageView(D.readUsage(USAGE, 7), [], "tokens");
    assert.strictEqual(tokens.total, 2001000);
    assert.strictEqual(tokens.models[0].cost, null);
    assert.deepStrictEqual([D.monthly(90), D.monthly(17.5), D.monthly(0)], ["$90 a month", "$17.50 a month", "Subscription"]);
    assert.strictEqual(D.usageView(null, [], "cost").total, 0);
});

const MIDNIGHT = new Date(2026, 11, 12).getTime() / 1000;
const today = (service, costs) => ({ id: service, name: service, unit: "calls", status: "ok", cost_kind: "estimate", limits: [], history: [{ day: "2026-12-12", cost: 1, tokens: 0 }], models: [],
    window: span(1, 1, costs.reduce((sum, c) => sum + (c || 0), 0)), hours: costs.map((cost, i) => ({ at: MIDNIGHT + i * 3600, cost, tokens: 0, calls: cost ? 1 : 0 })) });
const at = (hour, services) => D.usageView(D.readUsage(JSON.stringify({ generated: MIDNIGHT + hour * 3600, services }), 1), [], "cost");

test("today plots what each hour used, never a running total", () => {
    const view = at(2.5, [today("fish", [null, 0.5, 0.25]), today("groq", [null, null, 0.01])]);
    assert.deepStrictEqual(view.chart.points.map(p => [p.x * 24, p.name, p.total]), [[0.5, "00:00 to 01:00", 0], [1.5, "01:00 to 02:00", 0.5], [2.5, "02:00 to now", 0.26]]);
    assert.deepStrictEqual(view.chart.lines.map(l => l.id), ["fish", "groq"]);
    assert.deepStrictEqual([view.chart.peak, view.chart.least], [0.5, 0.01]);
    assert.deepStrictEqual(view.chart.ticks.map(t => t.text), ["00:00", "06:00", "12:00", "18:00", "24:00"]);
    assert.deepStrictEqual(view.slots.map(s => [s.name, s.total]), [["00:00", 0], ["01:00", 0.5], ["02:00", 0.26]]);
    assert.deepStrictEqual(at(1.5, [Object.assign(today("groq", []), { window: span(1, 1, 1) }), today("fish", [0.5, 0.25])]).slots.map(s => s.total), [0.5, 0.25]);
    assert.strictEqual(at(0.2, [today("fish", [null])]).chart.peak, 0);
    assert.deepStrictEqual(D.usageView(D.readUsage(USAGE, 1), [], "cost").chart.points.length, 2);
});

test("days plot what each day used, never a running total", () => {
    const got = JSON.parse(USAGE);
    got.services[1].history = [{ day: "2026-12-11", cost: 4, tokens: 0 }, { day: "2026-12-12", cost: 2, tokens: 0 }];
    const view = D.usageView(D.readUsage(JSON.stringify(got), 7), [], "cost");
    assert.deepStrictEqual(view.chart.points.map(p => p.total), [4, 2]);
});

test("spend with no hour or day stays in the total and out of the chart", () => {
    const view = at(2.5, [Object.assign(today("openrouter", [null, 0.01, 0.02]), { cost_kind: "provider", provider: { today: 0.2 }, window: span(9, 9, 0.03, 0, 4) })]);
    assert.strictEqual(view.total, 0.2);
    assert.deepStrictEqual(view.chart.points.map(p => p.total), [0, 0.01, 0.02]);
    assert.ok(Math.abs(view.unplaced - 0.17) < 1e-9);
    assert.strictEqual(at(2.5, [today("fish", [null, 0.5, 0.25])]).unplaced, 0);
});

test("a hub in another time zone still gets a whole day across", () => {
    const start = MIDNIGHT - 6 * 3600;
    const far = Object.assign(today("fish", []), { hours: [{ at: start, cost: 1 }, { at: start + 3600, cost: 1 }] });
    const chart = D.usageView(D.readUsage(JSON.stringify({ generated: start + 2 * 3600, services: [far] }), 1), [], "cost").chart;
    assert.deepStrictEqual(chart.points.map(p => p.x * 24), [0.5, 1.5]);
    assert.deepStrictEqual(chart.ticks.map(t => [t.x, t.text]), [[0, "18:00"], [0.25, "00:00"], [0.5, "06:00"], [0.75, "12:00"], [1, "18:00"]]);
});

test("a bill above what was counted goes to the one model without a price, or to a row of its own", () => {
    const costs = (models, calls = 50) => {
        const got = JSON.parse(USAGE);
        Object.assign(got.services[2], { window: span(calls, 50, 0.1, 0, 9), models });
        return D.usageView(D.readUsage(JSON.stringify(got), 1), ["claude", "fish"], "cost").models.map(m => [m.name, m.cost]);
    };
    const jev = { model: "jev", calls: 50, cost: 0.1, tokens: 0, unpriced: 9 };
    const other = { model: "other", calls: 1, cost: null, tokens: 0, unpriced: 1 };
    assert.deepStrictEqual(costs([jev, { model: "paid", calls: 1, cost: 0, tokens: 0, unpriced: 0 }]), [["jev", 1], ["paid", 0]]);
    assert.deepStrictEqual(costs([jev], 60), [["Not split by model", 0.9], ["jev", 0.1]]);
    assert.deepStrictEqual(costs([jev, other]), [["Not split by model", 0.9], ["jev", 0.1], ["other", null]]);
});

const scaleOf = (values, metric = "cost") => D.logScale({ peak: Math.max(...values), least: Math.min(...values.filter(v => v > 0)) }, metric);

test("the value axis is logarithmic with a tick per decade above a zero line", () => {
    const ticks = (values, metric) => scaleOf(values, metric).marks.map(m => m.text);
    assert.deepStrictEqual(ticks([0.0005, 0.64]), ["0", "$0.0001", "$0.001", "$0.01", "$0.10", "$1"]);
    assert.deepStrictEqual(ticks([0.01, 25]), ["0", "$0.01", "$0.10", "$1", "$10", "$100"]);
    assert.deepStrictEqual(ticks([0.001, 0.001]), ["0", "$0.001", "$0.01"]);
    assert.deepStrictEqual(ticks([12, 2.5e6], "tokens"), ["0", "10", "100", "1k", "10k", "100k", "1M", "10M"]);
    assert.deepStrictEqual(ticks([1, 1], "tokens"), ["0", "1", "10"]);
    assert.deepStrictEqual(D.logScale({ peak: 0, least: 0 }, "cost").marks, []);
    const heights = scaleOf([0.01, 1]).marks.map(m => m.at);
    assert.strictEqual(heights[0], 0);
    assert.strictEqual(heights[heights.length - 1], 1);
    assert.ok(heights[1] > 0);
    assert.ok(Math.abs(heights[2] - heights[1] - (heights[3] - heights[2])) < 1e-9);
    assert.deepStrictEqual(D.ticksThatFit([1, 2, 3, 4, 5, 6, 7], 3), [1, 4, 7]);
});

test("each service has its own line, zero sits on the baseline and nothing is dropped", () => {
    const point = (a, b) => ({ total: a + b, parts: [{ id: "big", name: "Big", value: a }, { id: "tiny", name: "Tiny", value: b }].filter(p => p.value) });
    const chart = { lines: [{ id: "big", name: "Big" }, { id: "tiny", name: "Tiny" }], points: [point(0, 0), point(0, 0), point(0.64, 0), point(0, 0.0005)], peak: 0.64, least: 0.0005 };
    const lines = D.plotLines(chart, D.logScale(chart, "cost"));
    assert.deepStrictEqual(lines.map(l => l.values), [[0, 0, 0.64, 0], [0, 0, 0, 0.0005]]);
    assert.deepStrictEqual(lines.map(l => l.runs), [[[1, 2, 3]], [[2, 3]]]);
    assert.deepStrictEqual(lines.map(l => l.heights.map(h => h > 0)), [[false, false, true, false], [false, false, false, true]]);
    assert.ok(lines[1].heights[3] > 0.2 && lines[1].heights[3] < lines[0].heights[2]);
});

test("an amount under a cent is written out on hover", () => {
    assert.deepStrictEqual([0, 0.00013, 0.0005, 0.0027, 0.0099, 0.01, 1.5].map(v => D.exact(v, "cost")), ["$0.00", "$0.00013", "$0.00050", "$0.0027", "$0.0099", "$0.01", "$1.50"]);
    assert.strictEqual(D.exact(61000, "tokens"), "61k");
});

test("what the usage page shows is kept, and junk falls back", () => {
    assert.deepStrictEqual(D.readUsageChoice('{"metric":"cost","days":7,"hidden":["fish"]}'), { metric: "cost", days: 7, hidden: ["fish"] });
    assert.deepStrictEqual(D.readUsageChoice('{"metric":"x","days":8}'), { metric: "limits", days: 30, hidden: [] });
    assert.deepStrictEqual(D.toggled(["a", "b"], "a"), ["b"]);
    const services = [{ id: "a", name: "A" }, { id: "b", name: "B" }, { id: "c", name: "C" }];
    assert.deepStrictEqual([[], ["a"], ["a", "b"], ["a", "b", "c"]].map(h => D.filterLabel(services, h)), ["All services", "2 services", "C", "No services"]);
    assert.strictEqual(D.shareText(0.004), "< 1%");
});

test("the launcher hands its draft over without wiping what the window holds", () => {
    const from = { draft: "two", addressed: "Milim", tiles: [{ path: "/tmp/a b.png", name: "shot.png", state: "ready" }], replyTo: { id: "4" }, editing: null };
    assert.deepStrictEqual(D.readHandoff(D.handoff(from)), { draft: "two", addressed: "Milim", files: [{ path: "/tmp/a b.png", name: "shot.png", id: "" }], replyTo: { id: "4" }, editing: null });
    assert.strictEqual(D.afterDraft("one \n", "two"), "one\ntwo");
    assert.strictEqual(D.afterDraft("kept", ""), "kept");
    assert.deepStrictEqual(D.readHandoff("{}"), { draft: "", addressed: "", files: [], replyTo: null, editing: null });
    assert.strictEqual(D.readHandoff("junk").draft, "");
    assert.deepStrictEqual(D.readHandoff(D.handoff({ ...from, later: [{ path: "/tmp/c.png", name: "c.png" }] })).files.map(f => f.path), ["/tmp/a b.png", "/tmp/c.png"]);
    assert.deepStrictEqual(D.readHandoff('{"files":["/tmp/old.png"]}').files, [{ path: "/tmp/old.png", name: "", id: "" }]);
    assert.deepStrictEqual(D.readHandoff(D.handoff({ ...from, tiles: [{ path: "", id: "f1", name: "x.png" }, { path: "", id: "f2", name: "y.png" }], stored: { f1: "/cache/f1" } })).files, [{ path: "/cache/f1", name: "x.png", id: "" }, { path: "", name: "y.png", id: "f2" }]);
});
