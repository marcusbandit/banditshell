pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    property var message: ({})
    property color worn: Appearance.colour.text
    property bool mirrored: false
    property bool told: false
    property bool copied: false

    signal replies

    readonly property var origin: root.message.origin ?? null
    readonly property bool playing: !!root.message.id && Diablo.voice?.message === root.message.id
    readonly property bool asked: !!root.message.id && Diablo.readingId === root.message.id && !root.playing
    readonly property bool saying: !!root.message.id && Diablo.voiceId === root.message.id
    readonly property string failed: Diablo.readFailedId === root.message.id ? Diablo.readFailed : ""
    readonly property var spoken: Diablo.voiceCues ? Logic.voiceParts(Diablo.messages.find(m => m.id === root.message.id) ?? root.message, true) : []
    readonly property string where: (root.origin?.parts ?? []).concat(root.message.at ? [Qt.formatTime(new Date(root.message.at), "HH:mm")] : []).concat(root.spoken).join(" · ")
    readonly property bool telling: !!root.origin?.rows?.length

    implicitHeight: bar.height + (facts.visible ? facts.height + Appearance.padding.small : 0)

    Timer {
        id: forget

        interval: 1200
        onTriggered: root.copied = false
    }

    Item {
        id: bar

        width: parent.width
        height: copy.height

        Row {
            id: buttons

            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight
            x: root.mirrored ? bar.width - width + Appearance.padding.small : -Appearance.padding.small

            Button {
                Accessible.name: root.playing || root.asked ? "Stop reading" : "Read aloud"

                visible: !root.message.mine && !!root.message.id && !!root.message.text
                style: "bare"
                size: 0
                icon: root.playing || root.asked ? "stop" : "volume_up"
                onClicked: root.playing || root.asked ? Diablo.stopReading() : Diablo.readAloud(root.message)
            }

            Button {
                Accessible.name: "Reply"

                visible: !!root.message.id
                style: "bare"
                size: 0
                icon: "reply"
                onClicked: root.replies()
            }

            Button {
                id: copy

                Accessible.name: root.copied ? "Copied" : "Copy"

                visible: !!root.message.text
                style: "bare"
                size: 0
                icon: root.copied ? "check" : "content_copy"
                onClicked: {
                    Diablo.copy(Logic.wordsOf(root.message, Diablo.voiceCues));
                    root.copied = true;
                    forget.restart();
                }
            }
        }

        Item {
            id: from

            Accessible.ignored: !root.telling
            Accessible.role: Accessible.Button
            Accessible.name: whence.text
            Accessible.checkable: true
            Accessible.checked: root.told
            Accessible.onPressAction: if (root.telling)
                root.told = !root.told

            anchors.verticalCenter: parent.verticalCenter
            x: root.mirrored ? buttons.x - width - Appearance.padding.small : buttons.x + buttons.width + Appearance.padding.small
            width: Math.min(line.implicitWidth, bar.width - buttons.width)
            height: parent.height

            Row {
                id: line

                anchors.verticalCenter: parent.verticalCenter
                spacing: Appearance.padding.small

                DiabloDots {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.asked
                    running: visible
                    dot: 5
                    colour: root.worn
                }

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.asked && name !== ""
                    name: root.failed ? "volume_off" : root.saying ? "graphic_eq" : root.origin?.icon ?? ""
                    size: Appearance.icon.small
                    color: root.failed ? Appearance.colour.alarm : root.saying ? root.worn : Appearance.colour.textFaint
                }

                StyledText {
                    id: whence

                    Accessible.ignored: root.telling

                    anchors.verticalCenter: parent.verticalCenter
                    text: root.failed || (root.saying ? "Speaking" : root.where)
                    font.family: Diablo.family
                    color: root.failed ? Appearance.colour.alarm : root.saying ? root.worn : opener.hovered || root.told ? Appearance.colour.textDim : Appearance.colour.textFaint
                }

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.telling && !root.failed && !root.saying
                    name: root.told ? "expand_less" : "expand_more"
                    size: Appearance.icon.small
                    color: opener.hovered || root.told ? Appearance.colour.textDim : Appearance.colour.textFaint
                }
            }

            HoverHandler {
                id: opener

                enabled: root.telling
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: root.telling
                onTapped: root.told = !root.told
            }
        }
    }

    Column {
        id: facts

        visible: root.told && root.telling
        x: root.mirrored ? root.width - width : 0
        y: bar.height + Appearance.padding.small
        width: Math.min(root.width, Appearance.sizes.launcherWidth * 0.6)
        spacing: Appearance.padding.small

        Repeater {
            model: facts.visible ? root.origin.rows : []

            delegate: Item {
                id: fact

                required property var modelData

                width: facts.width
                height: Math.max(label.implicitHeight, value.implicitHeight)

                StyledText {
                    id: label

                    width: Math.round(facts.width * 0.3)
                    text: fact.modelData.label
                    font.family: Diablo.family
                    elide: Text.ElideRight
                    color: Appearance.colour.textFaint
                }

                StyledText {
                    id: value

                    anchors.left: label.right
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.right: parent.right
                    text: fact.modelData.value
                    font.family: Diablo.family
                    wrapMode: Text.Wrap
                    color: Appearance.colour.textDim
                }
            }
        }
    }
}
