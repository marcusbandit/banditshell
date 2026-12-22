pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var words: [
        ["Mail", "Alex Example", "The train is at ten, see you there", "mail"],
        ["Calendar", "Lunch with Sam", "In 15 minutes", "calendar_month"],
        ["Music", "Now playing", "Example Song", "music_note"],
        ["Files", "Copy finished", "24 files", "folder"],
        ["Chat", "Robin", "Did you see the new version?", "chat"],
        ["Weather", "Rain at four", "Bring a coat", "rainy"],
        ["Updates", "3 updates ready", "", "update"],
        ["Clock", "Timer finished", "10 minutes", "timer"]
    ]

    readonly property int wanted: LivePreview.on && LivePreview.part === "notifications" && (!Focus.offStageScreen || Focus.offStageScreen === LivePreview.screen) && !Notifications.quiet ? Notifications.maxPopups : 0

    property var samples: []

    onWantedChanged: fill.restart()

    Connections {
        target: root.wanted > 0 || root.samples.length > 0 ? Notifications : null

        function onPopupsChanged(): void {
            fill.restart();
        }
    }

    Timer {
        id: fill

        interval: 80
        onTriggered: {
            const kept = root.samples.filter(e => e && !e.leaving && Notifications.popups.includes(e));
            const real = Notifications.popups.filter(e => !e.leaving && !kept.includes(e)).length;
            const need = Math.max(0, root.wanted - real);
            for (const extra of kept.splice(need))
                Notifications.expire(extra);
            const made = [];
            const used = kept.map(e => e.summary);
            for (const w of root.words.filter(w => !used.includes(w[1])).slice(0, need - kept.length))
                made.push(sample.createObject(root, {
                    sample: true,
                    appName: w[0],
                    summary: w[1],
                    body: w[2],
                    appIcon: w[3],
                    time: Date.now()
                }));
            root.samples = kept.concat(made);
            if (made.length)
                Notifications.popups = Notifications.popups.concat(made);
        }
    }

    Component {
        id: sample

        NotificationEntry {}
    }
}
