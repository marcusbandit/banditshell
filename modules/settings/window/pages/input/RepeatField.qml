import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property int delay: 600
    property int rate: 25
    property string typed: ""
    property string letter: ""

    readonly property bool keyable: true
    readonly property bool held: root.letter !== ""

    function hold(letter: string): void {
        root.letter = letter;
        root.typed = (root.typed + letter).slice(-200);
        again.interval = root.delay;
        again.restart();
    }

    function release(): void {
        root.letter = "";
        again.stop();
    }

    Accessible.role: Accessible.EditableText
    Accessible.name: "Test key repeat"

    height: 64

    onActiveFocusChanged: if (!root.activeFocus)
        root.release()

    Keys.onPressed: event => {
        const plain = event.text.length === 1 && event.text.trim() !== "" && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier));
        if (!plain && event.key !== Qt.Key_Backspace)
            return;
        event.accepted = true;
        if (event.isAutoRepeat)
            return;
        if (plain)
            root.hold(event.text);
        else
            root.typed = "";
    }
    Keys.onReleased: event => {
        if (!event.isAutoRepeat && root.held) {
            root.release();
            event.accepted = true;
        }
    }

    Timer {
        id: again

        repeat: true
        onTriggered: {
            again.interval = Math.max(1, Math.round(1000 / root.rate));
            root.typed = (root.typed + root.letter).slice(-200);
        }
    }

    FocusMark {
        shown: root.activeFocus
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.colour.fill
        rim: 1
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: root.forceActiveFocus()
    }

    SquircleRect {
        id: key

        x: 10
        y: 10
        width: 52
        height: 44
        radius: Appearance.rounding.small
        color: root.held ? Appearance.colour.chosen : Appearance.colour.fillStronger
        scale: root.held ? 0.94 : 1

        StyledText {
            Accessible.ignored: true
            anchors.centerIn: parent
            text: (root.letter || "A").toUpperCase()
            font.weight: Font.Bold
            color: root.held ? SettingsLook.inkOn(Appearance.colour.chosen) : Appearance.colour.text
        }

        MouseArea {
            Accessible.role: Accessible.Button
            Accessible.name: "Hold a key"
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: {
                root.forceActiveFocus();
                root.hold("a");
            }
            onReleased: root.release()
            onCanceled: root.release()
        }
    }

    Item {
        x: key.x + key.width + 16
        width: root.width - x - 16
        height: root.height
        clip: true

        StyledText {
            id: line

            Accessible.ignored: true
            x: Math.min(0, parent.width - width - 4)
            anchors.verticalCenter: parent.verticalCenter
            text: root.typed || "Hold a key"
            color: root.typed ? Appearance.colour.text : Appearance.colour.textFaint
        }

        SquircleRect {
            x: root.typed ? line.x + line.width + 2 : 0
            visible: root.activeFocus
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 22
            radius: 0
            color: Appearance.colour.text
        }
    }
}
