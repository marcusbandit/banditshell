pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property string family: Appearance.font.lock

    property bool open: false

    property string placement: "edge"

    readonly property bool side: root.placement !== "edge"

    readonly property var choices: [
        {
            key: "suspend",
            icon: "bedtime",
            label: "sleep"
        },
        {
            key: "reboot",
            icon: "restart_alt",
            label: "restart"
        },
        {
            key: "poweroff",
            icon: "power_settings_new",
            label: "shut down"
        }
    ]

    readonly property real bubble: Appearance.font.line.small + Appearance.padding.normal * 2
    readonly property real ringWidth: Math.max(2, Math.round(root.bubble / 16))

    readonly property real holdSpeed: 3.5
    readonly property int holdMs: Math.round(1000 * Math.log(20) / root.holdSpeed)

    property int pointed: -1
    property int held: -1

    readonly property string hint: {
        const pick = root.choices[root.held >= 0 ? root.held : root.pointed];
        if (!pick)
            return "";
        return root.held >= 0 ? `keep holding to ${pick.label}` : `hold to ${pick.label}`;
    }

    property string shownHint: ""

    onHintChanged: if (root.hint !== "")
        root.shownHint = root.hint

    function run(key: string): void {
        if (key === "suspend") {
            Suspension.perform("suspend");
            return;
        }
        const entry = Power.actions.find(action => action.key === key);
        if (entry)
            Power.run(entry);
    }

    implicitWidth: row.implicitWidth + (root.side ? reach.value : 0)
    implicitHeight: root.side ? root.bubble : label.implicitHeight + Appearance.padding.normal + root.bubble

    Follow {
        id: reach

        target: root.hint !== "" ? Appearance.padding.large + label.implicitWidth : 0
        speed: Appearance.animation.revealSpeed
    }

    Follow {
        id: rise

        target: root.side || root.open || root.held >= 0 ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
    }

    Follow {
        id: telling

        target: root.hint !== "" ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
    }

    Item {
        anchors.fill: parent

        opacity: rise.value
        visible: rise.value > 0.01

        transform: Translate {
            y: (1 - rise.value) * root.bubble
        }

        Text {
            id: label

            x: root.side ? row.width + Appearance.padding.large : (parent.width - label.width) / 2
            y: root.side ? (root.bubble - label.height) / 2 : 0
            text: root.shownHint
            color: Appearance.colour.textDim
            opacity: telling.value
            font.family: root.family
            font.pixelSize: Appearance.font.size.small
            renderType: Text.NativeRendering
        }

        Row {
            id: row

            x: root.side ? 0 : (parent.width - row.width) / 2
            y: parent.height - row.height
            spacing: root.side ? Appearance.padding.normal : Appearance.padding.large

            Repeater {
                model: root.choices

                delegate: Item {
                    id: choice

                    Accessible.role: Accessible.Button
                    Accessible.name: choice.modelData.label.charAt(0).toUpperCase() + choice.modelData.label.slice(1)
                    Accessible.description: choice.armed ? "Press again" : ""
                    Accessible.onPressAction: choice.press()

                    property bool armed: false

                    function press(): void {
                        if (!root.open)
                            return;
                        if (!choice.armed) {
                            choice.armed = true;
                            disarm.restart();
                            return;
                        }
                        choice.armed = false;
                        root.run(choice.modelData.key);
                    }

                    Timer {
                        id: disarm

                        interval: 4000
                        onTriggered: choice.armed = false
                    }

                    required property var modelData
                    required property int index

                    property bool fired: false
                    property real pressedAt: 0
                    property real elapsed: 0

                    readonly property real filled: Appearance.lessMotion ? choice.elapsed : Math.min(1, hold.value / 0.95)

                    width: root.bubble
                    height: root.bubble

                    scale: squeeze.value

                    Follow {
                        id: squeeze

                        target: press.pressed ? Appearance.press.ring : press.containsMouse ? 1.06 : 1
                        speed: Appearance.animation.trackSpeed
                        epsilon: 0.002
                    }

                    Follow {
                        id: hold

                        target: press.pressed ? 1 : 0
                        speed: press.pressed ? root.holdSpeed : Appearance.animation.revealSpeed
                    }

                    FrameAnimation {
                        running: press.pressed && !choice.fired
                        onTriggered: choice.elapsed = Math.min(1, (Date.now() - choice.pressedAt) / root.holdMs)
                    }

                    Timer {
                        id: guard

                        interval: root.holdMs
                        onTriggered: {
                            if (press.pressed && !choice.fired) {
                                choice.fired = true;
                                root.run(choice.modelData.key);
                            }
                        }
                    }

                    SquircleRect {
                        anchors.fill: parent
                        anchors.margins: -root.ringWidth
                        pill: "object"
                        color: Appearance.colour.ink
                    }

                    SquircleRect {
                        anchors.fill: parent
                        pill: "object"
                        color: press.containsMouse ? Appearance.colour.surfaceSolid : Appearance.withAlpha(Appearance.colour.ink, 0.85)
                        stroke: Appearance.colour.seam
                        strokeWidth: Appearance.stroke.line
                    }

                    ProgressRing {
                        anchors.centerIn: parent
                        visible: choice.filled > 0.005
                        size: root.bubble - root.ringWidth
                        thickness: root.ringWidth
                        track: "transparent"
                        colour: choice.modelData.key === "poweroff" ? Appearance.colour.alarm : Appearance.colour.accent
                        value: choice.filled
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: choice.modelData.icon
                        size: Math.round(root.bubble * 0.42)
                        color: press.containsMouse ? Appearance.colour.text : Appearance.colour.textDim
                    }

                    MouseArea {
                        id: press

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onContainsMouseChanged: root.pointed = press.containsMouse ? choice.index : (root.pointed === choice.index ? -1 : root.pointed)
                        onPressed: {
                            choice.fired = false;
                            choice.pressedAt = Date.now();
                            choice.elapsed = 0;
                            guard.restart();
                            root.held = choice.index;
                        }
                        onReleased: {
                            guard.stop();
                            choice.elapsed = 0;
                            root.held = -1;
                        }
                        onCanceled: {
                            guard.stop();
                            choice.elapsed = 0;
                            root.held = -1;
                        }
                    }
                }
            }
        }
    }
}
