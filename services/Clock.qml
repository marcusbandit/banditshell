pragma Singleton

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "alarms.js" as Alarms
import "clock-menu.js" as Menu

Singleton {
    id: root

    readonly property var settings: Config.values.clock

    readonly property int snoozeMinutes: root.settings.snoozeMinutes

    readonly property int ringMinutes: root.settings.ringMinutes

    readonly property int catchUpMinutes: root.settings.catchUpMinutes

    readonly property int timerMax: root.settings.timerMax
    readonly property int alarmMax: root.settings.alarmMax

    readonly property bool timersFull: Menu.timersFull(root.timers, root.timerMax)
    readonly property bool alarmsFull: root.alarms.length >= root.alarmMax
    readonly property int timersRunning: Menu.runningTimers(root.timers).length

    readonly property var timerPresets: Menu.TIMER_PRESETS

    function presetText(minutes: int): string {
        return Menu.presetText(minutes);
    }

    function fullNote(kind: string): string {
        return Menu.fullNote(kind, kind === "timer" ? root.timerMax : root.alarmMax);
    }

    function matchZones(query: string, max: int): var {
        return Menu.matchZones(root.allZones, [root.localZone, ...root.places], query, max);
    }

    function missingZoneText(query: string): string {
        return Menu.missingZoneText(query, [root.localZone, ...root.places]);
    }

    function hour12(hour: int): int {
        return Menu.hour12(hour);
    }

    function hour24(hour: int, pm: bool): int {
        return Menu.hour24(hour, pm);
    }

    function typedNumber(text: string, from: int, to: int): int {
        return Menu.typedNumber(text, from, to);
    }

    property var removed: null

    readonly property int undoMs: 6000

    function remember(kind: string, item: var, index: int, text: string): void {
        root.removed = {
            kind,
            item,
            index,
            text
        };
        forgetting.restart();
    }

    function dismiss(kind: string, id: string): void {
        if (kind === "alarm") {
            const at = root.alarms.findIndex(a => a.id === id);
            if (at < 0)
                return;
            const alarm = root.alarms[at];
            root.remember("alarm", alarm, at, `${TimeFormat.clock(alarm.hour, alarm.minute)}${alarm.label ? ` ${alarm.label}` : ""} alarm removed`);
            root.removeAlarm(id);
        } else if (kind === "timer") {
            const at = root.timers.findIndex(t => t.id === id);
            if (at < 0)
                return;
            const timer = root.timers[at];
            root.remember("timer", timer, at, `${timer.label || root.spanLabel(timer.total)} timer removed`);
            root.removeTimer(id);
        } else if (kind === "place") {
            if (!root.places.includes(id))
                return;
            root.remember("place", id, root.places.indexOf(id), `${root.cityOf(id)} removed`);
            root.removeZone(id);
        }
    }

    readonly property bool canUndo: {
        if (!root.removed)
            return false;
        if (root.removed.kind === "alarm")
            return !root.alarmsFull;
        if (root.removed.kind === "timer")
            return !root.timersFull;
        return true;
    }

    function undoRemove(): void {
        const gone = root.removed;
        if (!gone || !root.canUndo)
            return;
        forgetting.stop();
        root.removed = null;
        if (gone.kind === "alarm") {
            root.alarms = Menu.reinsert(root.alarms, gone.item, gone.index);
        } else if (gone.kind === "timer") {
            root.timers = Menu.reinsert(root.timers, gone.item, gone.index);
        } else if (gone.kind === "place") {
            if (root.places.includes(gone.item))
                return;
            root.places = Menu.reinsert(root.places, gone.item, gone.index);
            root.rebuildZones();
            root.refreshOffsets();
        }
        root.save();
    }

    Timer {
        id: forgetting

        interval: root.undoMs
        onTriggered: root.removed = null
    }

    readonly property var cloud: {
        const set = root.settings.cloud;
        return Array.isArray(set) && set.length > 0 ? set : Config.defaults.clock.cloud;
    }

    readonly property int cloudSeconds: root.settings.cloudSeconds
    readonly property int cloudReplyChars: root.settings.cloudReplyChars

    readonly property string path: `${Config.stateDir}/clock.json`

    property bool loaded: false

    property bool keep: true

    property var places: []

    property var allZones: []

    property string localZone: ""
    readonly property string localCity: root.cityOf(root.localZone)
    property int localOffset: 0

    property var zones: []

    property var offsetMap: ({})

    SharedService {
        id: link

        name: "clock"
        owner: root
        acts: ["addZone", "removeZone"]
        keys: ["places", "alarms", "localZone"]

        onTaken: changed => {
            if (changed.includes("localZone"))
                Date.timeZoneUpdated();
            if (changed.some(key => key !== "alarms"))
                root.refreshOffsets();
        }
    }

    function validZone(id: string): bool {
        return typeof id === "string" && /^[A-Za-z][A-Za-z0-9_+.-]*(\/[A-Za-z0-9_+.-]+)*$/.test(id) && id.length < 64;
    }

    function cityOf(id: string): string {
        if (!id)
            return "";
        return id.slice(id.lastIndexOf("/") + 1).replace(/_/g, " ");
    }

    function addZone(id: string): void {
        if (!root.validZone(id) || root.places.includes(id))
            return;

        if (id === root.localZone)
            return;
        link.ask("addZone", [id], false);
        root.places = [...root.places, id];
        root.save();
        root.refreshOffsets();
    }

    function removeZone(id: string): void {
        if (!root.places.includes(id))
            return;
        link.ask("removeZone", [id], false);
        root.places = root.places.filter(z => z !== id);
        root.rebuildZones();
        root.save();
    }

    function readLocalZone(): void {
        if (!zoneProc.running)
            zoneProc.running = true;
    }

    function loadZoneList(): void {
        if (root.allZones.length > 0 || zoneList.running)
            return;
        zoneList.running = true;
    }

    function zoneTime(offsetMinutes: int, at: double): var {
        const there = new Date(at + offsetMinutes * 60000);
        const here = new Date(at + root.localOffset * 60000);
        const hour = there.getUTCHours();
        const minute = there.getUTCMinutes();
        return {
            hour,
            minute,

            hourOfDay: hour + minute / 60,

            dayDelta: root.dayNumber(there) - root.dayNumber(here),
            text: TimeFormat.clock(hour, minute)
        };
    }

    function dayNumber(d: date): int {
        return Math.floor(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()) / 86400000);
    }

    function twoDigits(n: int): string {
        return n < 10 ? `0${n}` : `${n}`;
    }

    function offsetLabel(deltaMinutes: int): string {
        const sign = deltaMinutes < 0 ? "-" : "+";
        const abs = Math.abs(deltaMinutes);
        const h = Math.floor(abs / 60);
        const m = abs % 60;
        return m === 0 ? `${sign}${h}h` : `${sign}${h}h${root.twoDigits(m)}`;
    }

    property var timers: []

    property double tick: 0

    function remainingOf(timer: var, at: double): double {
        if (!timer)
            return 0;
        return timer.paused ? timer.left : Math.max(0, timer.deadline - at);
    }

    function startTimer(seconds: int, label: string): string {
        if (seconds <= 0)
            return "";
        let next = root.timers.slice();
        while (next.length >= root.timerMax) {
            const spent = next.findIndex(t => t.finished);
            if (spent < 0)
                return "";
            next.splice(spent, 1);
        }
        const now = Date.now();
        const total = seconds * 1000;
        const timer = {
            id: root.newId(),
            total,
            deadline: now + total,
            left: 0,
            paused: false,
            finished: false,
            label: label ?? "",
            quiet: false
        };
        next.push(timer);
        root.timers = next;
        root.save();
        return timer.id;
    }

    function startQuietTimer(seconds: int, label: string): string {
        const id = root.startTimer(seconds, label);
        const timer = root.timers.find(t => t.id === id);
        if (timer) {
            timer.quiet = true;
            root.save();
        }
        return id;
    }

    function toggleTimer(id: string): void {
        const timer = root.timers.find(t => t.id === id);
        if (!timer || timer.finished)
            return;
        const now = Date.now();
        if (timer.paused) {
            timer.deadline = now + timer.left;
            timer.left = 0;
            timer.paused = false;
        } else {
            timer.left = Math.max(0, timer.deadline - now);
            timer.paused = true;
        }

        root.timers = root.timers.slice();
        root.save();
    }

    function removeTimer(id: string): void {
        if (!root.timers.some(t => t.id === id))
            return;
        root.timers = root.timers.filter(t => t.id !== id);
        root.save();
    }

    property var alarms: []

    property var ringing: null

    property double ringingSince: 0
    property double ringingLate: 0

    signal fired(alarm: var)
    signal missed(alarm: var)
    signal actionFailed(alarm: var, code: int, output: string)
    signal timerFinished(timer: var)

    function nextFor(alarm: var, at: double): double {
        return Alarms.nextFor(alarm, at);
    }

    function addAlarm(): string {
        if (root.alarms.length >= root.alarmMax)
            return "";
        const now = new Date();
        const at = Alarms.occurrence(now, 0, now.getHours() + 1, 0);
        const alarm = {
            id: root.newId(),
            hour: new Date(at).getHours(),
            minute: 0,
            days: [],
            armed: true,
            label: "",
            mode: "none",
            payload: "",
            at,
            handledUntil: Date.now(),
            snoozedUntil: 0,
            missed: false
        };
        root.alarms = [...root.alarms, alarm];
        root.save();
        return alarm.id;
    }

    function setAlarm(id: string, fields: var): void {
        const alarm = root.alarms.find(a => a.id === id);
        if (!alarm)
            return;
        const before = {
            hour: alarm.hour,
            minute: alarm.minute,
            days: alarm.days.slice(),
            at: alarm.at
        };
        if (fields.hour !== undefined)
            alarm.hour = Math.max(0, Math.min(23, Math.round(fields.hour)));
        if (fields.minute !== undefined)
            alarm.minute = Math.max(0, Math.min(59, Math.round(fields.minute)));
        if (fields.days !== undefined)
            alarm.days = (fields.days ?? []).filter(d => d >= 0 && d <= 6).sort((a, b) => a - b);
        if (fields.label !== undefined)
            alarm.label = String(fields.label);
        if (fields.mode !== undefined)
            alarm.mode = ["none", "command", "cloud"].includes(fields.mode) ? fields.mode : "none";
        if (fields.payload !== undefined)
            alarm.payload = String(fields.payload);
        if (fields.armed !== undefined)
            alarm.armed = !!fields.armed;
        root.reschedule(alarm);
        if (alarm.days.length === 0)
            alarm.at = Alarms.oneOffAt(before, alarm, fields.at ?? 0, Date.now());
        root.alarms = root.alarms.slice();
        root.save();
    }

    function reschedule(alarm: var): void {
        const now = Date.now();
        alarm.handledUntil = now;
        alarm.snoozedUntil = 0;
        alarm.missed = false;
        if (alarm.days.length === 0)
            alarm.at = Alarms.nextClockTime(alarm.hour, alarm.minute, now);

        if (root.ringing && root.ringing.id === alarm.id)
            root.clearRinging();
    }

    function setAlarmArmed(id: string, on: bool): void {
        root.setAlarm(id, {
            armed: on
        });
    }

    function removeAlarm(id: string): void {
        const alarm = root.alarms.find(a => a.id === id);
        if (!alarm)
            return;
        if (root.ringing && root.ringing.id === id)
            root.clearRinging();
        root.alarms = root.alarms.filter(a => a.id !== id);
        root.save();
    }

    function snooze(): void {
        const alarm = root.ringing;
        if (!alarm)
            return;
        alarm.snoozedUntil = Date.now() + root.snoozeMinutes * 60000;
        root.clearRinging();
        root.alarms = root.alarms.slice();
        root.save();
    }

    function stop(): void {
        root.answer(false);
    }

    function answer(unanswered: bool): void {
        const alarm = root.ringing;
        if (!alarm)
            return;
        alarm.snoozedUntil = 0;
        alarm.missed = unanswered;
        if (alarm.days.length === 0)
            alarm.armed = false;
        root.clearRinging();
        root.alarms = root.alarms.slice();
        root.save();
    }

    function clearRinging(): void {
        root.ringing = null;
        root.ringingSince = 0;
        root.ringingLate = 0;
    }

    readonly property int tickMs: 1000

    readonly property real napMs: root.tickMs * 20

    Timer {
        interval: root.tickMs
        repeat: true

        running: root.loaded && !Host.guest && (root.ringing !== null || root.alarms.some(a => a.armed) || root.timers.some(t => !t.finished && !t.paused))
        onTriggered: root.beat()
    }

    function beat(): void {
        const now = Date.now();
        const slept = root.tick > 0 && now - root.tick > root.napMs;
        root.tick = now;

        if (slept)
            root.refreshOffsets();

        root.sweepTimers(now);
        root.sweepAlarms(now);
    }

    function sweepTimers(now: double): void {
        let changed = false;
        for (const timer of root.timers) {
            if (timer.finished || timer.paused || timer.deadline > now)
                continue;
            timer.finished = true;
            changed = true;
            if (!timer.quiet)
                root.notify("critical", "Timer done", timer.label ? `${timer.label} · ${root.spanLabel(timer.total)}` : root.spanLabel(timer.total), "alarm");
            root.timerFinished(timer);
        }
        if (changed) {
            root.timers = root.timers.slice();
            root.save();
        }
    }

    function sweepAlarms(now: double): void {

        if (root.ringing && now - root.ringingSince > root.ringMinutes * 60000)
            root.answer(true);

        if (root.ringing)
            return;

        const catchUpMs = root.catchUpMinutes * 60000;
        let changed = false;
        for (const alarm of root.alarms) {
            const due = Alarms.pendingFor(alarm, now);
            if (due <= 0)
                continue;
            const late = now - due;
            alarm.handledUntil = due;
            changed = true;

            if (late > catchUpMs) {

                alarm.missed = true;
                alarm.snoozedUntil = 0;
                if (alarm.days.length === 0)
                    alarm.armed = false;
                root.notify("normal", root.alarmTitle(alarm, due), `Missed ${root.spanLabel(late)} ago. This machine cannot wake itself for an alarm.`, "alarm");
                root.missed(alarm);
                continue;
            }

            alarm.missed = false;
            root.ringing = alarm;
            root.ringingSince = now;
            root.ringingLate = late;
            root.notify("critical", root.alarmTitle(alarm, due), late > 60000 ? `Late by ${root.spanLabel(late)}. This machine cannot wake itself for an alarm.` : "", "alarm");
            root.run(alarm);
            root.fired(alarm);
            break;
        }
        if (changed) {
            root.alarms = root.alarms.slice();
            root.save();
        }
    }

    function alarmTitle(alarm: var, due: double): string {
        const at = new Date(due);
        const when = TimeFormat.time(at, false);
        return alarm.label ? `${when}  ${alarm.label}` : `Alarm ${when}`;
    }

    function spanLabel(ms: double): string {
        const total = Math.max(0, Math.round(ms / 1000));
        const h = Math.floor(total / 3600);
        const m = Math.floor((total % 3600) / 60);
        const s = total % 60;
        if (h > 0)
            return m > 0 ? `${h}h ${m}m` : `${h}h`;
        if (m > 0)
            return s > 0 ? `${m}m ${s}s` : `${m}m`;
        return `${s}s`;
    }

    property int serial: 0

    function newId(): string {
        root.serial += 1;
        return `${Date.now().toString(36)}-${root.serial.toString(36)}`;
    }

    function run(alarm: var): void {
        if (!alarm.payload)
            return;

        if (alarm.mode === "command") {
            root.spawn(["sh", "-c", alarm.payload], alarm);
            return;
        }

        if (alarm.mode === "cloud") {
            const template = Array.isArray(root.cloud) ? root.cloud : [];
            if (template.length === 0) {

                root.report(alarm, -1, "The clock.cloud template is empty, so there was nothing to send the message to.");
                return;
            }

            root.spawn(["timeout", "-k", "5", `${root.cloudSeconds}`, ...template, alarm.payload], alarm);
        }
    }

    function notify(urgency: string, summary: string, body: string, kind: string): void {
        Notify.post({
            urgency,
            summary,
            body,
            kind
        });
    }

    function report(alarm: var, code: int, output: string): void {
        const detail = (output ?? "").trim().split("\n").filter(l => l.trim()).pop() ?? "";
        root.notify("critical", `${alarm.mode === "cloud" ? "Cloud message" : "Alarm command"} failed`, detail ? `exit ${code} · ${detail}` : `exit ${code}`, "error");
        root.actionFailed(alarm, code, output ?? "");
    }

    function spawn(argv: var, alarm: var): void {
        taskComponent.createObject(root, {
            command: argv,
            alarm,
            running: true
        });
    }

    Component {
        id: taskComponent

        Process {
            id: task

            property var alarm: null
            property string out: ""
            property string err: ""

            stdout: StdioCollector {
                onStreamFinished: task.out = text
            }

            stderr: StdioCollector {
                onStreamFinished: task.err = text
            }

            onExited: (code, status) => {
                if (task.alarm) {
                    if (code !== 0) {
                        root.report(task.alarm, code, task.err || task.out);
                    } else if (task.alarm.mode === "cloud" && task.out.trim()) {

                        const reply = task.out.trim();
                        root.notify("normal", root.alarmTitle(task.alarm, Date.now()), reply.length > root.cloudReplyChars ? `${reply.slice(0, root.cloudReplyChars)}...` : reply, "alarm");
                    }
                }

                task.destroy();
            }
        }
    }

    Process {
        id: zoneProc

        running: true

        command: ["sh", "-c", `z=$(timedatectl show -p Timezone --value 2>/dev/null); [ -n "$z" ] || z=$(readlink -f /etc/localtime 2>/dev/null | sed 's|.*/zoneinfo/||'); [ -n "$z" ] || z=$(cat /etc/timezone 2>/dev/null); [ -n "$z" ] || z=UTC; printf '%s\\n' "$z"`]

        stdout: StdioCollector {
            onStreamFinished: {
                const id = text.trim();
                root.localZone = root.validZone(id) ? id : "UTC";
                root.refreshOffsets();
            }
        }
    }

    Process {
        id: zoneList

        command: ["sh", "-c", "timedatectl list-timezones 2>/dev/null || (cd \"${TZDIR:-/usr/share/zoneinfo}\" 2>/dev/null && find . -type f ! -path './posix/*' ! -path './right/*' ! -name '*.tab' ! -name '*.zi' ! -name '*.list' ! -name 'leapseconds' ! -name 'Factory' ! -name 'localtime' | sed 's|^\\./||' | sort)"]

        stdout: StdioCollector {
            onStreamFinished: {

                root.allZones = text.split("\n").map(l => l.trim()).filter(id => root.validZone(id));
            }
        }
    }

    Process {
        id: offsetProc

        property bool again: false

        stdout: StdioCollector {
            onStreamFinished: root.applyOffsets(text)
        }

        onExited: {
            if (!offsetProc.again)
                return;
            offsetProc.again = false;

            Qt.callLater(root.refreshOffsets);
        }
    }

    function refreshOffsets(): void {

        if (!root.localZone)
            return;
        if (offsetProc.running) {
            offsetProc.again = true;
            return;
        }

        const ids = [root.localZone, ...root.places].filter((id, i, all) => root.validZone(id) && all.indexOf(id) === i);
        const list = ids.map(id => `'${id}'`).join(" ");

        offsetProc.command = ["sh", "-c", `for z in ${list}; do printf '%s %s\\n' "$z" "$(TZ="$z" date +%z)"; done`];
        offsetProc.running = true;
    }

    function applyOffsets(text: string): void {
        const map = {};
        for (const line of text.split("\n")) {
            const m = line.trim().match(/^(\S+)\s+([+-])(\d{2})(\d{2})$/);
            if (!m)
                continue;
            map[m[1]] = (m[2] === "-" ? -1 : 1) * (Number(m[3]) * 60 + Number(m[4]));
        }

        if (map[root.localZone] === undefined)
            return;
        root.localOffset = map[root.localZone];
        root.offsetMap = map;
        root.rebuildZones();
    }

    function rebuildZones(): void {
        const rows = [];
        for (const id of root.places) {
            const offset = root.offsetMap[id];

            if (offset === undefined)
                continue;
            rows.push({
                id,
                city: root.cityOf(id),
                offsetMinutes: offset,
                deltaMinutes: offset - root.localOffset
            });
        }
        rows.sort((a, b) => a.deltaMinutes - b.deltaMinutes || a.city.localeCompare(b.city));
        root.zones = rows;
    }

    Timer {
        id: hourly

        interval: 60000
        repeat: false
        running: true

        function rearm(): void {
            const now = new Date();
            hourly.interval = Math.max(1000, Alarms.occurrence(now, 0, now.getHours() + 1, 0) + 1000 - now.getTime());
            hourly.restart();
        }

        onTriggered: {
            root.refreshOffsets();
            hourly.rearm();
        }

        Component.onCompleted: rearm()
    }

    function save(): void {
        if (Host.guest || !root.loaded || !root.keep)
            return;

        store.setText(JSON.stringify({
            zones: root.places,
            timers: root.timers,
            alarms: root.alarms
        }, null, 4) + "\n");
    }

    FileView {
        id: store

        path: root.path
        printErrors: false

        onLoaded: {
            let disk = null;
            try {
                disk = JSON.parse(text());
            } catch (e) {

                console.warn(`Clock: ${root.path} is not valid JSON; running with no alarms and leaving the file alone.`, e);
                root.keep = false;
            }
            root.adopt(disk);
        }

        onLoadFailed: err => {

            if (err === FileViewError.FileNotFound) {
                root.adopt(null);
            } else {
                console.warn(`Clock: could not read ${root.path} (${err}); alarms set now will not be kept.`);
                root.keep = false;
                root.adopt(null);
            }
        }
    }

    function adopt(disk: var): void {
        if (root.loaded)
            return;

        const now = Date.now();
        const catchUpMs = root.catchUpMinutes * 60000;

        root.places = (Array.isArray(disk?.zones) ? disk.zones : []).filter(id => root.validZone(id));

        root.alarms = (Array.isArray(disk?.alarms) ? disk.alarms : []).filter(a => a && Number.isFinite(a.hour) && Number.isFinite(a.minute)).map(a => ({
                    id: typeof a.id === "string" && a.id ? a.id : root.newId(),
                    hour: Math.max(0, Math.min(23, Math.round(a.hour))),
                    minute: Math.max(0, Math.min(59, Math.round(a.minute))),
                    days: (Array.isArray(a.days) ? a.days : []).filter(d => Number.isFinite(d) && d >= 0 && d <= 6).sort((x, y) => x - y),
                    armed: !!a.armed,
                    label: typeof a.label === "string" ? a.label : "",
                    mode: ["none", "command", "cloud"].includes(a.mode) ? a.mode : "none",
                    payload: typeof a.payload === "string" ? a.payload : "",
                    at: Number.isFinite(a.at) ? a.at : 0,

                    handledUntil: Number.isFinite(a.handledUntil) ? a.handledUntil : 0,
                    snoozedUntil: Number.isFinite(a.snoozedUntil) ? a.snoozedUntil : 0,
                    missed: !!a.missed
                }));

        for (const alarm of root.alarms)
            if (alarm.days.length === 0 && !alarm.at)
                alarm.at = Alarms.nextClockTime(alarm.hour, alarm.minute, now);

        root.timers = (Array.isArray(disk?.timers) ? disk.timers : []).filter(t => t && Number.isFinite(t.total) && t.total > 0).map(t => ({
                    id: typeof t.id === "string" && t.id ? t.id : root.newId(),
                    total: t.total,
                    deadline: Number.isFinite(t.deadline) ? t.deadline : 0,
                    left: Number.isFinite(t.left) ? Math.max(0, t.left) : 0,
                    paused: !!t.paused,
                    finished: false,
                    label: typeof t.label === "string" ? t.label : "",
                    quiet: !!t.quiet
                })).map(t => {
            if (!t.paused)
                t.finished = t.deadline <= now;
            return t;
        }).filter(t => t.paused || !t.finished || now - t.deadline <= catchUpMs);

        root.loaded = true;
        root.rebuildZones();
        root.refreshOffsets();
    }
}
