pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import Quickshell.Services.UPower
import "battery.js" as LowBattery

Singleton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice

    readonly property bool available: !!device?.isLaptopBattery

    readonly property real energy: device?.energy ?? 0
    readonly property real capacity: device?.energyCapacity ?? 0

    readonly property real percentage: root.capacity > 0 ? Math.max(0, Math.min(1, root.energy / root.capacity)) : (device?.percentage ?? 0)

    readonly property int percent: LowBattery.percentOf(root.percentage)

    readonly property string deviceState: {
        switch (device?.state) {
        case UPowerDeviceState.Charging:
            return "charging";
        case UPowerDeviceState.FullyCharged:
            return "full";
        case UPowerDeviceState.PendingCharge:
            return "pendingCharge";
        case UPowerDeviceState.Discharging:
            return "discharging";
        default:
            return "other";
        }
    }

    readonly property bool onBattery: UPower.onBattery
    readonly property string phase: LowBattery.phaseOf(root.deviceState, root.onBattery)

    readonly property bool charging: root.phase === "charging"
    readonly property bool full: root.phase === "full"

    readonly property real rate: Math.abs(device?.changeRate ?? 0)
    readonly property string flow: LowBattery.flow(device?.changeRate ?? 0, root.phase)

    readonly property int heldAt: ChargeLimit.helper && ChargeLimit.current > 0 && ChargeLimit.current < 100 ? ChargeLimit.current : 0

    readonly property real designCapacity: sysfs.designWh
    readonly property int cycles: sysfs.cycleCount
    readonly property bool healthKnown: root.health > 0

    readonly property real health: root.designCapacity > 0 && root.capacity > 0 ? Math.min(100, root.capacity / root.designCapacity * 100) : (device?.healthSupported ? device.healthPercentage : 0)

    readonly property int secondsLeft: charging ? (device?.timeToFull ?? 0) : (device?.timeToEmpty ?? 0)
    readonly property bool estimating: available && (charging || phase === "battery") && secondsLeft <= 0

    readonly property real lowThreshold: Config.values.battery.warnAt / 100
    readonly property real rearmThreshold: root.lowThreshold + LowBattery.rearmMargin
    readonly property string nearlyEmpty: Config.values.battery.nearlyEmpty

    readonly property bool low: available && onBattery && percentage <= lowThreshold

    readonly property bool reading: available && capacity > 0 && energy > 0

    property string stage: "ok"

    function considerWarning(): void {
        if (Host.guest)
            return;
        const step = LowBattery.lowStep(root.stage, {
            reading: root.reading,
            onBattery: root.onBattery,
            percentage: root.percentage,
            warnAt: root.lowThreshold,
            action: root.nearlyEmpty
        });
        root.stage = step.stage;

        grace.running = step.stage === "counting";

        const left = root.timeLabel();
        if (step.say === "warn")
            root.notify("critical", `Battery low, ${root.percent}%`, left && left !== "estimating" ? `${left}. Find a charger.` : "Find a charger.");
        else if (step.say === "countdown")
            root.notify("critical", `Battery nearly empty, ${root.percent}%`, LowBattery.countdownMessage(root.nearlyEmpty, LowBattery.graceSeconds));
    }

    function nearlyEmptyChoice(action: string): string {
        return LowBattery.nearlyEmptyChoice(action);
    }

    function nearlyEmptyAction(choice: string): string {
        return LowBattery.nearlyEmptyAction(choice);
    }

    function actNearlyEmpty(): void {
        if (root.stage !== "counting")
            return;
        root.stage = "acted";
        Suspension.perform(root.nearlyEmpty);
    }

    function notify(urgency: string, summary: string, body: string): void {
        Notify.post({
            urgency,
            summary,
            body,
            kind: "battery"
        });
    }

    Timer {
        id: grace

        interval: LowBattery.graceSeconds * 1000
        onTriggered: root.actNearlyEmpty()
    }

    Connections {
        target: SessionControl

        function onSleepingChanged(): void {
            if (SessionControl.sleeping)
                return;
            root.stage = LowBattery.afterResume(root.stage);
            root.considerWarning();
        }
    }

    onLowThresholdChanged: root.considerWarning()
    onNearlyEmptyChanged: root.considerWarning()
    onPercentageChanged: root.considerWarning()
    onOnBatteryChanged: root.considerWarning()
    onReadingChanged: root.considerWarning()

    readonly property string state: !available ? "no battery" : LowBattery.stateText(phase, heldAt)
    readonly property string note: !available ? "" : LowBattery.noteText(phase, heldAt)

    function timeLabel(): string {
        return available ? LowBattery.timeText(phase, secondsLeft) : "";
    }

    readonly property var chargingSteps: [20, 30, 50, 60, 80, 90]

    function icon(): string {
        if (!available)
            return "power";

        if (root.full || percentage >= 1)
            return charging ? "battery_charging_full" : "battery_full";

        if (!charging)
            return `battery_${Math.min(6, Math.floor(percentage * 7))}_bar`;

        const want = percentage * 100;
        const step = root.chargingSteps.reduce((best, s) => Math.abs(s - want) < Math.abs(best - want) ? s : best);
        return `battery_charging_${step}`;
    }

    readonly property QtObject sysfs: QtObject {
        property real designWh: 0
        property int cycleCount: 0
    }

    Process {
        id: probe

        running: true
        command: ["sh", "-c", `
for b in /sys/class/power_supply/BAT*; do
  [ -d "$b" ] || continue
  d=0
  [ -r "$b/energy_full_design" ] && d=$(cat "$b/energy_full_design")
  if [ "$d" = 0 ] && [ -r "$b/charge_full_design" ] && [ -r "$b/voltage_min_design" ]; then
    d=$(( $(cat "$b/charge_full_design") * $(cat "$b/voltage_min_design") / 1000000 ))
  fi
  c=0
  [ -r "$b/cycle_count" ] && c=$(cat "$b/cycle_count")
  echo "$d $c"
  exit 0
done
`]

        stdout: StdioCollector {

            onStreamFinished: {
                const parts = text.trim().split(/\s+/);
                if (parts.length < 2)
                    return;

                const design = Number(parts[0]);
                const count = Number(parts[1]);
                if (Number.isFinite(design) && design > 0)
                    root.sysfs.designWh = design / 1000000;
                if (Number.isFinite(count) && count >= 0)
                    root.sysfs.cycleCount = count;
            }
        }
    }

    Timer {

        interval: 60 * 60 * 1000
        running: root.available
        repeat: true
        onTriggered: probe.running = true
    }

    readonly property string logPath: `${Config.stateDir}/battery-health.json`

    property bool logLoaded: false
    property bool logKeep: true

    property var samples: []
    property int logRevision: 0

    readonly property int keepSamples: 3700

    function dayKey(ms: double): string {
        const d = new Date(ms);
        const m = `0${d.getMonth() + 1}`.slice(-2);
        const day = `0${d.getDate()}`.slice(-2);
        return `${d.getFullYear()}-${m}-${day}`;
    }

    function record(): void {
        if (Host.guest || !root.logLoaded || !root.available || root.capacity <= 0)
            return;

        const now = Date.now();
        const key = root.dayKey(now);
        const sample = {
            d: key,
            t: now,

            cap: Math.round(root.capacity * 100) / 100,
            design: Math.round(root.designCapacity * 100) / 100,
            cycles: root.cycles
        };

        const at = root.samples.findIndex(s => s.d === key);
        if (at >= 0) {
            const was = root.samples[at];

            if (was.cap === sample.cap && was.cycles === sample.cycles && was.design === sample.design)
                return;
            root.samples[at] = sample;
        } else {
            root.samples.push(sample);
            root.pruneLog();
        }

        root.logRevision += 1;
        root.saveLog();
    }

    function pruneLog(): void {
        if (root.samples.length > root.keepSamples)
            root.samples = root.samples.slice(root.samples.length - root.keepSamples);
    }

    function absorbLog(disk: var): void {
        const known = new Map();
        for (const s of root.samples)
            known.set(s.d, s);

        let news = false;
        for (const s of disk) {
            const mine = known.get(s.d);
            if (!mine) {
                root.samples.push(s);
                known.set(s.d, s);
                news = true;
            } else if (s.t > mine.t) {
                mine.t = s.t;
                mine.cap = s.cap;
                mine.design = s.design;
                mine.cycles = s.cycles;
                news = true;
            }
        }

        if (!news)
            return;

        root.samples.sort((a, b) => a.d < b.d ? -1 : a.d > b.d ? 1 : 0);
        root.logRevision += 1;
    }

    function saveLog(): void {
        if (!root.logLoaded || !root.logKeep)
            return;
        healthStore.setText(JSON.stringify(root.samples) + "\n");
    }

    readonly property var firstSample: {
        const live = root.logRevision;
        return root.samples.length > 0 ? root.samples[0] : null;
    }

    readonly property var lastSample: {
        const live = root.logRevision;
        return root.samples.length > 0 ? root.samples[root.samples.length - 1] : null;
    }

    readonly property bool tracking: {
        const live = root.logRevision;
        return root.samples.length >= 2;
    }

    readonly property real lostWh: root.tracking ? root.firstSample.cap - root.lastSample.cap : 0

    FileView {
        id: healthStore

        path: root.logPath

        watchChanges: true
        printErrors: false

        onFileChanged: reload()

        onLoaded: {
            let disk = [];
            try {
                const data = JSON.parse(text());

                disk = (Array.isArray(data) ? data : []).filter(s => s && typeof s.d === "string" && typeof s.t === "number" && typeof s.cap === "number").sort((a, b) => a.d < b.d ? -1 : a.d > b.d ? 1 : 0);
            } catch (e) {

                if (root.logLoaded)
                    return;

                console.warn(`Battery: ${root.logPath} is not valid JSON; keeping health history in memory only and leaving the file alone.`, e);
                root.logKeep = false;
            }

            if (root.logLoaded)
                return root.absorbLog(disk);

            root.samples = disk;
            root.logLoaded = true;
            root.logRevision += 1;

            Qt.callLater(root.record);
        }

        onLoadFailed: err => {

            if (root.logLoaded)
                return;

            if (err !== FileViewError.FileNotFound) {
                console.warn(`Battery: could not read ${root.logPath} (${err}); keeping health history in memory only.`);
                root.logKeep = false;
            }
            root.logLoaded = true;
            root.record();
        }
    }

    onCapacityChanged: Qt.callLater(root.record)
    onDesignCapacityChanged: Qt.callLater(root.record)

    Timer {

        interval: 60 * 60 * 1000
        running: root.logLoaded && root.available
        repeat: true
        onTriggered: root.record()
    }
}
