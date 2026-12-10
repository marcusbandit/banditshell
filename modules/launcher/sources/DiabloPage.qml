pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import "../../files/markdown.js" as Markdown
import "../../../services/diablo.js" as Logic

Item {
    id: root

    property string typed: ""
    property string query: ""
    property string selection: ""
    property var view: null

    signal leave(var what)
    signal launch(var what)
    signal back
    signal retitle(string text)
    signal asks(Item item, var actions, real x, real y)
    signal cleared
    signal escaped

    readonly property string draft: input.text.trim()
    readonly property real face: Math.round(Appearance.sizes.launcherIcon * 1.1)
    readonly property var turns: Logic.turns(Diablo.messages)
    readonly property color voice: root.colourOf(Diablo.addressed)
    readonly property bool readsLong: true
    readonly property real lineHeight: Math.ceil(input.font.pixelSize * 1.45)
    readonly property int tallest: 8
    readonly property string linkColour: String(Appearance.colour.accent)
    property int waited: 0
    property real now: Date.now()

    readonly property bool holdsFocus: true

    implicitHeight: Appearance.sizes.rowHeight * 18

    Component.onCompleted: {
        Diablo.watch();
        Qt.callLater(root.cleared);
    }
    Component.onDestruction: Diablo.unwatch()

    function takeFocus(): void {
        input.forceActiveFocus();
        input.cursorPosition = input.length;
    }

    function send(): void {
        if (!root.draft || Diablo.waiting)
            return;
        Diablo.send(root.draft);
        input.clear();
        Diablo.draft = "";
        scroller.pinned = true;
        scroller.toEnd();
    }

    function claimKey(event: var): bool {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            root.switchSpeaker();
            return true;
        }
        if (!Logic.sends(event.key, event.modifiers))
            return false;
        root.send();
        return true;
    }

    function switchSpeaker(): void {
        Diablo.addressed = Logic.otherSpeaker(Diablo.addressed);
    }

    function colourOf(name: string): color {
        return Logic.speakerOf(name) === "Milim" ? Appearance.colour.speakerMilim : Appearance.colour.speakerDiablo;
    }

    function reply(text: string): string {
        return Markdown.tintLinks(Markdown.inert(Markdown.flattenHeadings(text)), root.linkColour);
    }

    Timer {
        interval: 1000
        repeat: true
        running: Diablo.waiting
        onRunningChanged: root.waited = 0
        onTriggered: root.waited += 1
    }

    Timer {
        interval: 30000
        repeat: true
        running: Diablo.offline
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    Column {
        anchors.centerIn: scroller
        spacing: Appearance.padding.card
        visible: Diablo.loaded && !Diablo.messages.length && !Diablo.waiting

        DiabloFace {
            anchors.horizontalCenter: parent.horizontalCenter
            size: root.face * 3
            colour: root.colourOf("Diablo")
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Diablo"
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.DemiBold
            color: root.colourOf("Diablo")
        }
    }

    Flickable {
        id: scroller

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: composer.top
        anchors.bottomMargin: Appearance.padding.normal
        contentHeight: chat.implicitHeight + Appearance.padding.card * 2
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        property bool pinned: true

        function toEnd(): void {
            scroller.contentY = Math.max(0, scroller.contentHeight - scroller.height);
        }

        onContentHeightChanged: if (scroller.pinned)
            scroller.toEnd()
        onHeightChanged: if (scroller.pinned)
            scroller.toEnd()
        onMovementEnded: scroller.pinned = scroller.atYEnd

        WheelStep {
            flick: scroller

            onBegan: scroller.pinned = false
            onEnded: scroller.pinned = scroller.contentY >= scroller.contentHeight - scroller.height - 2
        }

        Column {
            id: chat

            x: Appearance.padding.normal
            y: Appearance.padding.card
            width: scroller.width - Appearance.padding.normal * 2
            spacing: Appearance.padding.card * 1.5

            Repeater {
                model: root.turns

                delegate: Item {
                    id: entry

                    required property var modelData
                    readonly property color worn: root.colourOf(entry.modelData.name)

                    width: chat.width
                    height: entry.modelData.mine ? bubble.height : card.height

                    SquircleRect {
                        id: bubble

                        visible: entry.modelData.mine
                        anchors.right: parent.right
                        width: Math.min(mine.implicitWidth, chat.width * 0.84) + Appearance.padding.normal * 2
                        height: mine.implicitHeight + Appearance.padding.normal * 1.25
                        radius: Appearance.rounding.large * 1.2
                        cornerPower: 4.2
                        topRightRadius: Appearance.rounding.small
                        color: Appearance.colour.fillStronger

                        Text {
                            id: mine

                            x: Appearance.padding.normal
                            y: Appearance.padding.normal * 0.625
                            width: Math.min(implicitWidth, chat.width * 0.84)
                            text: entry.modelData.mine ? entry.modelData.lines.join("\n\n") : ""
                            wrapMode: Text.Wrap
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.normal
                            lineHeight: 1.15
                            renderType: Text.NativeRendering
                            color: Appearance.colour.text
                        }
                    }

                    SquircleRect {
                        id: card

                        visible: !entry.modelData.mine
                        width: chat.width
                        height: visible ? said.y + said.height + Appearance.padding.card : 0
                        radius: Appearance.rounding.large * 1.2
                        cornerPower: 4.2
                        topLeftRadius: Appearance.rounding.small
                        color: Appearance.withAlpha(Appearance.blend(Appearance.colour.surfaceSolid, entry.worn, 0.04), 0.92)
                        stroke: Appearance.blend(Appearance.colour.surfaceSolid, entry.worn, 0.38)
                        strokeWidth: Appearance.stroke.line

                        Row {
                            id: name

                            x: Appearance.padding.card
                            y: Appearance.padding.card
                            spacing: Appearance.padding.small

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: entry.modelData.name.toUpperCase()
                                font.pixelSize: Appearance.font.size.small
                                font.letterSpacing: 0.8
                                color: Appearance.blend(Appearance.colour.textDim, entry.worn, 0.7)
                            }

                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: entry.modelData.offline
                                text: "offline"
                                font.pixelSize: Appearance.font.size.small
                                color: Appearance.colour.textFaint
                            }
                        }

                        Column {
                            id: said

                            x: Appearance.padding.card
                            y: name.y + name.height + Appearance.padding.small
                            width: card.width - Appearance.padding.card * 2
                            spacing: Appearance.padding.normal

                            Repeater {
                                model: entry.modelData.mine ? [] : entry.modelData.lines

                                delegate: Text {
                                    id: line

                                    required property string modelData

                                    width: said.width
                                    text: root.reply(line.modelData)
                                    textFormat: Text.MarkdownText
                                    wrapMode: Text.Wrap
                                    font.family: Appearance.font.family
                                    font.pixelSize: Appearance.font.size.normal
                                    lineHeight: 1.15
                                    renderType: Text.NativeRendering
                                    color: Appearance.colour.text

                                    onLinkActivated: link => {
                                        if (/^(https?|mailto):/i.test(link))
                                            Quickshell.execDetached(["xdg-open", link]);
                                    }

                                    HoverHandler {
                                        cursorShape: line.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: chat.width
                height: Math.max(dots.height, working.implicitHeight)
                visible: Diablo.waiting

                DiabloDots {
                    id: dots

                    x: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    colour: Appearance.colour.textDim
                    running: Diablo.waiting
                }

                StyledText {
                    id: working

                    x: dots.x + dots.width + Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    text: Logic.waitText(root.waited, Diablo.step)
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.textFaint
                }
            }

            Item {
                visible: !!Diablo.error && !Diablo.waiting
                width: chat.width
                height: failed.implicitHeight + Appearance.padding.card * 2

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.large * 1.2
                    cornerPower: 4.2
                    topLeftRadius: Appearance.rounding.small
                    color: Appearance.withAlpha(Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.alarm, 0.04), 0.92)
                    stroke: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.alarm, 0.38)
                    strokeWidth: Appearance.stroke.line
                }

                StyledText {
                    id: failed

                    x: Appearance.padding.card
                    anchors.verticalCenter: parent.verticalCenter
                    width: chat.width - Appearance.padding.card * 2
                    text: Diablo.error
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.alarm
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    Item {
        id: composer

        readonly property real padY: Appearance.padding.normal * 0.75
        readonly property real inset: Appearance.padding.normal

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        anchors.bottomMargin: Appearance.padding.normal
        height: Math.max(sendButton.height + composer.padY * 2, Math.min(root.lineHeight * root.tallest, input.contentHeight) + composer.padY * 2)

        SquircleRect {
            anchors.fill: parent
            radius: Math.min(composer.height / 2, Appearance.rounding.large * 1.2)
            color: input.activeFocus ? Appearance.colour.fillStrong : Appearance.colour.fill
            stroke: input.activeFocus ? Qt.alpha(root.voice, 0.5) : "transparent"
            strokeWidth: Appearance.stroke.line
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => {
                input.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        Button {
            id: speaker

            anchors.left: parent.left
            anchors.leftMargin: composer.padY
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.padY
            text: Diablo.addressed
            size: 0
            paint: Qt.alpha(root.voice, 0.18)
            onClicked: {
                root.switchSpeaker();
                root.takeFocus();
            }
        }

        Flickable {
            id: field

            anchors.left: speaker.right
            anchors.leftMargin: Appearance.padding.small
            anchors.right: sendButton.left
            anchors.rightMargin: Appearance.padding.small
            anchors.top: parent.top
            anchors.topMargin: composer.padY
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.padY
            clip: true
            contentWidth: width
            contentHeight: input.contentHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: input.contentHeight > field.height

            WheelStep {
                flick: field
            }

            TextEdit {
                id: input

                width: field.width
                height: Math.max(field.height, contentHeight)
                verticalAlignment: TextEdit.AlignVCenter
                wrapMode: TextEdit.Wrap
                text: Diablo.draft
                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.size.normal
                renderType: Text.NativeRendering
                color: Appearance.colour.text
                selectionColor: Qt.alpha(root.voice, 0.35)
                selectedTextColor: Appearance.colour.text
                selectByMouse: true

                onTextChanged: Diablo.draft = input.text

                onCursorRectangleChanged: {
                    if (cursorRectangle.y < field.contentY)
                        field.contentY = cursorRectangle.y;
                    else if (cursorRectangle.y + cursorRectangle.height > field.contentY + field.height)
                        field.contentY = cursorRectangle.y + cursorRectangle.height - field.height;
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        root.escaped();
                        event.accepted = true;
                    } else if (Logic.sends(event.key, event.modifiers)) {
                        root.send();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        root.switchSpeaker();
                        event.accepted = true;
                    }
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === "" && !input.inputMethodComposing
                    text: Diablo.offline ? `Message ${Diablo.addressed} offline` : `Message ${Diablo.addressed}`
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.textFaint
                }
            }
        }

        Button {
            id: sendButton

            anchors.right: parent.right
            anchors.rightMargin: composer.padY
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.padY
            icon: "arrow_upward"
            style: root.draft && !Diablo.waiting ? "accent" : "plate"
            paint: root.draft && !Diablo.waiting ? root.voice : undefined
            size: 0
            interactive: !!root.draft && !Diablo.waiting
            onClicked: root.send()
        }
    }

    PageFooter {
        id: footer

        anchors.bottom: parent.bottom
        width: root.width
        icon: Diablo.offline ? "cloud_off" : "forum"
        title: Diablo.offline ? `Offline · ${Logic.freshness(Diablo.snapshot.made, root.now)}` : "Diablo"
        primary: root.draft && !Diablo.waiting ? "Send" : ""
        onPrimed: root.send()
    }
}
