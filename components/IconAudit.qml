pragma Singleton

import QtQuick
import qs.config

Item {
    id: root

    property var pending: []
    property var known: ({})
    readonly property string family: Appearance.font.icon

    onFamilyChanged: root.known = ({})

    TextMetrics {
        id: probe

        font.family: root.family
        font.pixelSize: Appearance.font.iconSize
    }

    function has(name: string): bool {
        if (!name)
            return true;
        if (name in root.known)
            return root.known[name];
        probe.text = name;
        const ok = probe.width <= probe.font.pixelSize * 1.7;
        root.known[name] = ok;
        return ok;
    }

    function watch(icon: var): void {
        if (!root.pending.includes(icon))
            root.pending.push(icon);
        timer.restart();
    }

    Timer {
        id: timer

        interval: Appearance.animation.wait.slow

        onTriggered: {
            const icons = root.pending;
            root.pending = [];
            for (const icon of icons)
                if (icon && icon.lost)
                    console.warn(`Icon: "${icon.name}" is not in ${Appearance.font.icon}; drawing ${icon.fallback} instead.`);
        }
    }
}
