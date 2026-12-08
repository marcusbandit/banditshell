import QtQuick
import QtMultimedia
import Quickshell

Item {
    id: root

    readonly property var names: ["hover", "open", "ring", "select", "cancel", "edge", "tick0", "tick1", "tick2", "tick3", "tick4"]
    property var loaded: ({})

    function play(name: string): void {
        const effect = root.loaded[name];
        if (!effect)
            return;
        effect.stop();
        effect.play();
    }

    Instantiator {
        model: root.names

        delegate: SoundEffect {
            required property string modelData

            source: Quickshell.shellPath(`assets/sounds/arc/${modelData}.wav`)
            volume: 0.55
        }

        onObjectAdded: (index, effect) => {
            const next = Object.assign({}, root.loaded);
            next[effect.modelData] = effect;
            root.loaded = next;
        }
        onObjectRemoved: (index, effect) => {
            const next = Object.assign({}, root.loaded);
            delete next[effect.modelData];
            root.loaded = next;
        }
    }
}
