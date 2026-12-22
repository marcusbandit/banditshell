pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "shortcuts.js" as Shortcuts

Item {
    id: root

    property var used: ({})
    property var lit: ({})

    signal struck(string name)

    readonly property bool roomy: root.width >= 520
    readonly property var sections: (Keyboards.board ? Keyboards.board.sections : Keyboards.template).filter(s => s.id !== "numpad" && (root.roomy || s.id !== "nav" && s.id !== "print"))
    readonly property real across: root.sections.reduce((most, s) => Math.max(most, s.x + s.width), 1)
    readonly property real down: root.sections.reduce((most, s) => Math.max(most, s.y + s.height), 1)
    readonly property real pitch: root.width / root.across
    readonly property real seam: Math.max(2, root.pitch * 0.08)
    readonly property var cells: root.sections.reduce((all, s) => all.concat(s.keys.map(k => Object.assign({}, k, {
                    x: s.x + k.x,
                    y: s.y + k.y,
                    names: Shortcuts.namesOf(k)
                }))), [])

    readonly property var caps: ({
            super: "Super",
            shift: "Shift"
        })

    readonly property var signs: ({
            backspace: "backspace",
            tab: "keyboard_tab",
            "caps lock": "keyboard_capslock",
            enter: "keyboard_return",
            shift: "shift",
            super: "keyboard_command_key",
            menu: "menu"
        })

    height: root.down * root.pitch - root.seam

    Repeater {
        model: root.cells

        delegate: Item {
            id: key

            required property var modelData

            readonly property string name: key.modelData.names[0] ?? ""
            readonly property bool stepped: key.modelData.foot > 0 && key.modelData.h > 1
            readonly property bool lit: key.modelData.names.some(n => root.lit[n])
            readonly property bool used: key.modelData.names.some(n => root.used[n])
            readonly property real leg: key.modelData.foot * root.pitch - root.seam
            readonly property real round: Math.min(Appearance.rounding.small, root.pitch * 0.2)
            readonly property color paint: tone.value
            readonly property color ink: key.lit ? SettingsLook.inkOn(Appearance.colour.chosen) : key.used ? Appearance.colour.text : Appearance.colour.textFaint

            Accessible.role: Accessible.Button
            Accessible.name: key.name || "Key"
            Accessible.checkable: true
            Accessible.checked: key.lit
            Accessible.onPressAction: root.struck(key.name)

            x: key.modelData.x * root.pitch
            y: key.modelData.y * root.pitch
            width: key.modelData.w * root.pitch - root.seam
            height: key.modelData.h * root.pitch - root.seam
            scale: push.value

            FollowColour {
                id: tone

                target: key.lit ? Appearance.colour.chosen : key.used || press.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fill
                speed: Appearance.animation.revealSpeed
            }

            Follow {
                id: push

                target: press.pressed ? 0.94 : 1
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            SquircleRect {
                id: head

                width: parent.width
                height: key.stepped ? root.pitch - root.seam : parent.height
                radius: key.round
                bottomRightRadius: key.stepped ? 0 : key.round
                color: key.paint
            }

            SquircleRect {
                visible: key.stepped
                x: parent.width - width
                y: head.height
                width: key.leg
                height: parent.height - head.height
                radius: key.round
                topLeftRadius: 0
                topRightRadius: 0
                color: key.paint
            }

            StyledText {
                id: word

                readonly property real fit: Math.min(1, (key.width - 4) / Math.max(1, word.implicitWidth))

                Accessible.ignored: true
                anchors.centerIn: head
                visible: word.fit >= 0.7
                scale: word.fit
                text: key.modelData.cap || root.caps[key.name] || ""
                color: key.ink
                font.weight: key.lit ? Font.Bold : Font.Normal
            }

            Icon {
                id: sign

                anchors.centerIn: head
                visible: !word.visible && !!root.signs[key.name]
                name: root.signs[key.name] ?? ""
                size: Math.min(20, key.height * 0.62)
                color: key.ink
            }

            MouseArea {
                id: press

                anchors.fill: parent
                hoverEnabled: true
                enabled: key.name !== ""
                cursorShape: Qt.PointingHandCursor
                onClicked: root.struck(key.name)
            }
        }
    }
}
