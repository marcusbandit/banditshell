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
    readonly property real textLeft: root.face + Appearance.padding.normal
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
        if (!Logic.sends(event.key, event.modifiers))
            return false;
        root.send();
        return true;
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
        spacing: Appearance.padding.large
        visible: Diablo.loaded && !Diablo.messages.length && !Diablo.waiting

        DiabloFace {
            anchors.horizontalCenter: parent.horizontalCenter
            size: root.face * 3
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Diablo"
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.DemiBold
            color: Appearance.colour.text
        }
    }

    Flickable {
        id: scroller

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: composer.top
        anchors.bottomMargin: Appearance.padding.normal
        contentHeight: chat.implicitHeight + Appearance.padding.large * 2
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
            y: Appearance.padding.large
            width: scroller.width - Appearance.padding.normal * 2
            spacing: Appearance.padding.large * 1.5

            Repeater {
                model: Diablo.messages

                delegate: Item {
                    id: entry

                    required property var modelData

                    width: chat.width
                    height: entry.modelData.mine ? bubble.height : Math.max(root.face, said.y + said.height)

                    SquircleRect {
                        id: bubble

                        visible: entry.modelData.mine
                        anchors.right: parent.right
                        width: Math.min(mine.implicitWidth, chat.width * 0.75) + Appearance.padding.normal * 2
                        height: mine.implicitHeight + Appearance.padding.normal * 1.5
                        radius: Appearance.rounding.normal
                        color: Appearance.colour.fillStrong

                        Text {
                            id: mine

                            x: Appearance.padding.normal
                            y: Appearance.padding.normal * 0.75
                            width: Math.min(implicitWidth, chat.width * 0.75)
                            text: entry.modelData.mine ? entry.modelData.text : ""
                            wrapMode: Text.Wrap
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.normal
                            lineHeight: 1.15
                            renderType: Text.NativeRendering
                            color: Appearance.colour.text
                        }
                    }

                    DiabloFace {
                        visible: !entry.modelData.mine
                        y: Math.round((name.height - root.face) / 2)
                        size: root.face
                    }

                    Row {
                        id: name

                        visible: !entry.modelData.mine
                        x: root.textLeft
                        spacing: Appearance.padding.small

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: entry.modelData.name || "Diablo"
                            font.pixelSize: Appearance.font.size.small
                            font.weight: Font.DemiBold
                            color: Appearance.colour.textDim
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !!entry.modelData.offline
                            text: "offline"
                            font.pixelSize: Appearance.font.size.small
                            color: Appearance.colour.textFaint
                        }
                    }

                    Text {
                        id: said

                        visible: !entry.modelData.mine
                        x: root.textLeft
                        y: name.height + Appearance.padding.small
                        width: chat.width - root.textLeft
                        text: entry.modelData.mine ? "" : root.reply(entry.modelData.text)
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
                            cursorShape: said.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
                        }
                    }
                }
            }

            Item {
                width: chat.width
                height: root.face
                visible: Diablo.waiting

                DiabloFace {
                    size: root.face
                    busy: Diablo.waiting
                }

                StyledText {
                    x: root.textLeft
                    anchors.verticalCenter: parent.verticalCenter
                    text: Logic.waitText(root.waited, Diablo.step)
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.textFaint
                }
            }

            Item {
                visible: !!Diablo.error && !Diablo.waiting
                width: chat.width
                height: Math.max(root.face, failed.implicitHeight)

                DiabloFace {
                    size: root.face
                    colour: Appearance.colour.alarm
                }

                StyledText {
                    id: failed

                    x: root.textLeft
                    anchors.verticalCenter: parent.verticalCenter
                    width: chat.width - root.textLeft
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
            radius: Appearance.rounding.normal
            color: input.activeFocus ? Appearance.colour.fillStrong : Appearance.colour.fill
            stroke: input.activeFocus ? Appearance.colour.separator : "transparent"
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

        Flickable {
            id: field

            anchors.left: parent.left
            anchors.leftMargin: composer.inset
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
                selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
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
                    }
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === "" && !input.inputMethodComposing
                    text: Diablo.offline ? "Message Diablo offline" : "Message Diablo"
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
