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

    readonly property string draft: root.query.trim()
    readonly property real face: Math.round(Appearance.sizes.launcherIcon * 1.5)
    readonly property real textLeft: root.face + Appearance.padding.normal
    property int waited: 0

    implicitHeight: Appearance.sizes.rowHeight * 18

    Component.onCompleted: Diablo.watch()
    Component.onDestruction: Diablo.unwatch()

    function send(): void {
        if (!root.draft || Diablo.waiting)
            return;
        Diablo.send(root.draft);
        root.cleared();
        scroller.pinned = true;
    }

    function claimKey(event: var): bool {
        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)
            return false;
        root.send();
        return true;
    }

    Timer {
        interval: 1000
        repeat: true
        running: Diablo.waiting
        onRunningChanged: root.waited = 0
        onTriggered: root.waited += 1
    }

    Component {
        id: diabloFace

        Image {
            width: root.face
            height: root.face
            source: Diablo.face
            sourceSize.width: root.face * 2
            sourceSize.height: root.face * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
        }
    }

    Column {
        anchors.centerIn: scroller
        spacing: Appearance.padding.normal
        visible: Diablo.loaded && !Diablo.messages.length && !Diablo.waiting

        Image {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.face * 3
            height: root.face * 3
            source: Diablo.face
            sourceSize.width: root.face * 6
            sourceSize.height: root.face * 6
            fillMode: Image.PreserveAspectFit
            asynchronous: true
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
        anchors.bottom: footer.top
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
            spacing: Appearance.padding.large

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
                        width: Math.min(mine.implicitWidth, chat.width * 0.7) + Appearance.padding.normal * 2
                        height: mine.implicitHeight + Appearance.padding.small * 2
                        radius: Appearance.rounding.normal
                        color: Appearance.colour.fillStrong

                        Text {
                            id: mine

                            x: Appearance.padding.normal
                            y: Appearance.padding.small
                            width: Math.min(implicitWidth, chat.width * 0.7)
                            text: entry.modelData.mine ? entry.modelData.text : ""
                            wrapMode: Text.Wrap
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.normal
                            renderType: Text.NativeRendering
                            color: Appearance.colour.text
                        }
                    }

                    Loader {
                        active: !entry.modelData.mine
                        sourceComponent: diabloFace
                    }

                    StyledText {
                        id: name

                        visible: !entry.modelData.mine
                        x: root.textLeft
                        text: entry.modelData.name || "Diablo"
                        font.pixelSize: Appearance.font.size.small
                        font.weight: Font.DemiBold
                        color: Appearance.colour.text
                    }

                    Text {
                        id: said

                        visible: !entry.modelData.mine
                        x: root.textLeft
                        y: name.height + Appearance.padding.small / 2
                        width: chat.width - root.textLeft
                        text: entry.modelData.mine ? "" : Markdown.inert(Markdown.flattenHeadings(entry.modelData.text))
                        textFormat: Text.MarkdownText
                        wrapMode: Text.Wrap
                        font.family: Appearance.font.family
                        font.pixelSize: Appearance.font.size.normal
                        renderType: Text.NativeRendering
                        color: Appearance.colour.text
                        linkColor: Appearance.colour.accent

                        onLinkActivated: link => {
                            if (/^https?:\/\//i.test(link))
                                Quickshell.execDetached(["xdg-open", link]);
                        }
                    }
                }
            }

            Item {
                width: chat.width
                height: root.face
                visible: Diablo.waiting

                Loader {
                    sourceComponent: diabloFace

                    SequentialAnimation on opacity {
                        running: Diablo.waiting
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 0.45
                            duration: 700
                            easing.type: Easing.InOutSine
                        }

                        NumberAnimation {
                            to: 1
                            duration: 700
                            easing.type: Easing.InOutSine
                        }
                    }
                }

                StyledText {
                    x: root.textLeft
                    anchors.verticalCenter: parent.verticalCenter
                    text: Logic.waitText(root.waited, Diablo.step)
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.textFaint
                }
            }

            StyledText {
                visible: !!Diablo.error && !Diablo.waiting
                x: root.textLeft
                width: chat.width - root.textLeft
                text: Diablo.error
                font.pixelSize: Appearance.font.size.normal
                color: Appearance.colour.alarm
                wrapMode: Text.Wrap
            }
        }
    }

    PageFooter {
        id: footer

        anchors.bottom: parent.bottom
        width: root.width
        icon: "forum"
        title: "Diablo"
        primary: root.draft && !Diablo.waiting ? "Send" : ""
        onPrimed: root.send()
    }
}
