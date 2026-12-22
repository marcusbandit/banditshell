pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import "../../../services/diablo.js" as Logic
import "../../../services/diablo-images.js" as Images

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: "Diablo"

    property string typed: ""
    property string query: ""
    property string selection: ""
    property var view: null
    property bool detached: false
    readonly property real column: root.detached ? Math.min(root.width, Math.round(Appearance.sizes.launcherWidth * 1.15)) : root.width
    readonly property real textSize: Diablo.readSize
    property bool followsVoice: true
    property bool resumes: false
    property string leftAt: ""
    readonly property string newest: root.turns[root.turns.length - 1]?.key ?? ""

    signal leave(var what)
    signal launch(var what)
    signal back
    signal retitle(string text)
    signal asks(Item item, var actions, real x, real y)
    signal cleared
    signal escaped

    readonly property string draft: input.words.trim()
    readonly property real face: Math.round(Appearance.sizes.launcherIcon * 1.1)
    readonly property var turns: Logic.turns(Diablo.messages, root.now)
    readonly property string recipient: Diablo.recipient(root.draft)
    readonly property color voice: root.recipient ? root.colourOf(root.recipient) : Appearance.colour.text
    readonly property bool readsLong: true
    readonly property int tallest: 8
    readonly property string linkColour: String(Appearance.colour.accent)
    property real now: Date.now()

    readonly property bool holdsFocus: true

    implicitHeight: Appearance.sizes.rowHeight * 18

    onFollowsVoiceChanged: if (!root.followsVoice)
        root.resumes = false
    onNewestChanged: root.resume()

    function resume(): void {
        if (!root.resumes || Diablo.voice || root.newest === root.leftAt)
            return;
        root.resumes = false;
        scroller.follow();
    }

    Component.onCompleted: {
        Diablo.watch();
        Qt.callLater(root.cleared);
    }
    Component.onDestruction: Diablo.unwatch()

    function takeFocus(): void {
        input.forceActiveFocus();
        input.cursorPosition = input.length;
    }

    readonly property bool canSend: (!!root.draft || Diablo.tiles.length > 0) && Diablo.tilesReady

    function send(): void {
        if (!root.canSend)
            return;
        Diablo.send(root.draft, root.detached);
        input.show("");
        Diablo.draft = "";
        scroller.follow();
    }

    function move(): void {
        if (root.detached)
            root.back();
        else
            root.leave(() => Diablo.showWindow());
    }

    function openActions(): void {
        root.asks(footer, (Diablo.movable ? [
            {
                icon: root.detached ? "close" : "open_in_new",
                label: root.detached ? "Close window" : "Detach",
                run: () => root.move()
            }
        ] : []).concat([
            {
                icon: "swap_horiz",
                label: `Talk to ${Logic.otherSpeaker(root.recipient)}`,
                run: () => root.address(Logic.otherSpeaker(root.recipient))
            },
            {
                icon: Diablo.voiceCues ? "check_box" : "check_box_outline_blank",
                label: "Voice cues",
                run: () => {
                    Diablo.toggleVoiceCues();
                    root.takeFocus();
                }
            }
        ], root.detached ? [
            {
                icon: "bar_chart",
                label: "Usage",
                run: () => Diablo.usageOpen = true
            }
        ] : []), footer.width / 2, footer.height / 2);
    }

    function claimKey(event: var): bool {
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            root.switchSpeaker();
            return true;
        }
        if (event.key === Qt.Key_K && (event.modifiers & Qt.ControlModifier)) {
            root.openActions();
            return true;
        }
        if (!Logic.sends(event.key, event.modifiers))
            return false;
        root.send();
        return true;
    }

    function address(name: string): void {
        if (Diablo.offline)
            return;
        Diablo.addressed = Logic.speakerOf(name);
        const fromEnd = input.length - input.cursorPosition;
        const head = Images.headOf(input.words, input.files);
        Diablo.draft = head + Logic.addressTo(input.words.slice(head.length), name);
        root.takeFocus();
        input.cursorPosition = Math.max(0, input.length - fromEnd);
    }

    function switchSpeaker(): void {
        const kept = Logic.recipientOf(Logic.addressTo(Images.unmarked(input.words, input.files), ""), "", false);
        root.address(root.recipient !== "Milim" ? "Milim" : kept === "Milim" ? "Diablo" : "");
    }

    function colourOf(name: string): color {
        return Logic.speakerOf(name) === "Milim" ? Appearance.colour.speakerMilim : Appearance.colour.speakerDiablo;
    }

    function attachFile(): void {
        if (Diablo.roomForFiles && Diablo.online)
            chooser.open("Attach file", "*");
    }

    function replyTo(message: var): void {
        Diablo.replyWith(message);
        root.takeFocus();
    }

    function openMessage(message: var, at: Item, x: real, y: real): void {
        const acts = [];
        if (message.id)
            acts.push({
                icon: "reply",
                label: "Reply",
                run: () => root.replyTo(message)
            });
        if (message.text)
            acts.push({
                icon: "content_copy",
                label: "Copy",
                run: () => Diablo.copy(Logic.wordsOf(message, Diablo.voiceCues))
            });
        if (message.id && message.text && !message.mine)
            acts.push(Diablo.voice?.message === message.id ? {
                icon: "stop",
                label: "Stop reading",
                run: () => Diablo.stopReading()
            } : {
                icon: "volume_up",
                label: "Read aloud",
                run: () => Diablo.readAloud(message)
            });
        if (message.id && message.mine && !Diablo.waiting)
            acts.push({
                icon: "edit",
                label: "Edit",
                run: () => root.startEdit(message)
            });
        if (message.id && !message.mine && !message.offline && Diablo.online && !Diablo.waiting)
            acts.push({
                icon: "refresh",
                label: "Ask again",
                run: () => Diablo.askAgain(message, root.detached)
            });
        if (acts.length)
            root.asks(at, acts, x, y);
    }

    function typeOn(text: string): void {
        root.takeFocus();
        input.putWords(text);
    }

    function attachAll(paths: var): void {
        const tiles = paths.slice(0, Logic.roomLeft(Diablo.tiles)).map(path => Diablo.attach(path, "", "")).filter(Boolean);
        input.putImages(tiles.filter(t => t.linked));
        input.forceActiveFocus();
    }

    function showImages(files: var, file: var): void {
        viewer.files = files;
        viewer.index = Math.max(0, files.findIndex(f => Images.keyOf(f) === Images.keyOf(file)));
        viewer.active = true;
    }

    function viewTile(tile: var): void {
        root.showImages(Diablo.tiles.filter(t => Logic.isImage(t.type)), tile);
    }

    function removeTile(tile: var): void {
        if (!tile.linked || !input.unlink(tile))
            Diablo.detach(tile.key);
        input.forceActiveFocus();
    }

    function keepInView(at: Item, top: real, bottom: real): void {
        if (!root.followsVoice)
            return;
        const y = at.mapToItem(chat, 0, 0).y + chat.y;
        const margin = scroller.height * 0.2;
        if (y + top < scroller.contentY + Appearance.padding.card || y + bottom > scroller.contentY + scroller.height - margin) {
            if (scroller.pinned) {
                root.resumes = true;
                root.leftAt = root.newest;
            }
            scroller.pinned = false;
            wheel.scrollTo(y + top - scroller.height * 0.35);
        }
    }

    Connections {
        target: Diablo

        function onVoiceIdChanged(): void {
            root.followsVoice = true;
        }

        function onVoiceChanged(): void {
            root.resume();
        }
    }

    function startEdit(message: var): void {
        Diablo.edit(message);
        Diablo.draft = message.text;
        root.takeFocus();
    }

    function dropMode(): bool {
        if (Diablo.editing) {
            Diablo.dropEdit();
            input.show("");
            return true;
        }
        if (Diablo.replyTo) {
            Diablo.replyTo = null;
            return true;
        }
        return false;
    }

    FileChooser {
        id: chooser

        holder: root
        onPicked: path => root.attachAll([path])
        onCancelled: root.takeFocus()
    }

    DropArea {
        id: dropping

        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: drop => {
            root.attachAll((drop.urls ?? []).map(url => Logic.localPath(String(url))).filter(Boolean));
            drop.accept();
        }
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
        visible: Diablo.loaded && !Diablo.messages.length && !Diablo.waiting && !Diablo.spoken.length

        DiabloFace {
            anchors.horizontalCenter: parent.horizontalCenter
            size: root.face * 3
            colour: root.colourOf("Diablo")
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Diablo"
            font.family: Diablo.family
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
        anchors.bottom: live.top
        anchors.bottomMargin: Appearance.padding.normal
        contentHeight: chat.implicitHeight + Appearance.padding.card * 2
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton
        clip: true

        property bool pinned: true
        property bool reached: true
        property real seenY: 0

        function toEnd(): void {
            if (wheel.gliding)
                wheel.scrollTo(wheel.end());
            else
                scroller.contentY = wheel.end();
        }

        function settle(): void {
            if (scroller.reached || Logic.atEnd(wheel.goal, wheel.end()))
                scroller.follow();
            else
                scroller.pinned = false;
        }

        onContentYChanged: {
            if (Math.abs(scroller.contentY - scroller.seenY) < 1)
                return;
            scroller.seenY = scroller.contentY;
            scroller.reached = Logic.atEnd(scroller.contentY, wheel.end());
        }

        function follow(): void {
            scroller.toEnd();
            scroller.pinned = true;
        }

        onContentHeightChanged: if (scroller.pinned)
            scroller.toEnd()
        onHeightChanged: if (scroller.pinned)
            scroller.toEnd()
        onMovementStarted: {
            scroller.pinned = false;
            root.followsVoice = false;
        }
        onMovementEnded: scroller.settle()

        WheelStep {
            id: wheel

            flick: scroller

            onBegan: {
                scroller.pinned = false;
                root.followsVoice = false;
            }
            onGoalChanged: if (wheel.gliding)
                scroller.pinned = Logic.atEnd(wheel.goal, wheel.end())
            onEnded: scroller.settle()
        }

        Column {
            id: chat

            x: Math.round((scroller.width - chat.width) / 2)
            y: Appearance.padding.card
            width: root.column - Appearance.padding.normal * 2
            spacing: Appearance.padding.card * 1.5

            Repeater {
                model: ScriptModel {
                    values: root.turns
                    objectProp: "stamp"
                }

                delegate: Column {
                    id: entry

                    required property var modelData
                    required property int index
                    readonly property color worn: root.colourOf(entry.modelData.name)
                    readonly property bool joinedBelow: Logic.joined(root.turns, entry.index + 1) || entry.index === root.turns.length - 1 && aloud.joinedAbove

                    width: chat.width
                    spacing: Appearance.padding.card
                    bottomPadding: entry.joinedBelow ? Appearance.padding.card - chat.spacing : 0

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: entry.modelData.day !== ""
                        text: entry.modelData.day
                        font.family: Diablo.family
                        font.pixelSize: Appearance.font.size.small
                        font.letterSpacing: 0.8
                        color: Appearance.colour.textFaint
                    }

                    Item {
                        width: chat.width
                        height: actions.y + actions.height

                        Row {
                            id: sentTo

                            readonly property string name: entry.modelData.mine ? entry.modelData.message.to : ""

                            anchors.right: parent.right
                            anchors.rightMargin: Appearance.padding.small
                            visible: !!sentTo.name
                            height: visible ? implicitHeight + Appearance.padding.small : 0
                            spacing: Appearance.padding.small

                            Icon {
                                y: Math.round((sentName.height - height) / 2)
                                name: "arrow_forward"
                                size: Appearance.icon.small
                                color: sentName.color
                            }

                            StyledText {
                                id: sentName

                                text: sentTo.name.toUpperCase()
                                font.family: Diablo.family
                                font.pixelSize: Appearance.font.size.small
                                font.letterSpacing: 0.8
                                color: Appearance.blend(Appearance.colour.textDim, root.colourOf(sentTo.name), 0.7)
                            }
                        }

                        SquircleRect {
                            id: bubble

                            readonly property real room: chat.width * 0.84

                            visible: entry.modelData.mine
                            y: sentTo.height
                            anchors.right: parent.right
                            width: mineMessage.used + Appearance.padding.normal * 2
                            height: visible ? mineMessage.height + Appearance.padding.normal * 1.25 : 0
                            radius: Appearance.rounding.large * 1.2
                            cornerPower: 4.2
                            topRightRadius: Appearance.rounding.small
                            color: Appearance.colour.fillStronger

                            DiabloMessage {
                                id: mineMessage

                                x: Appearance.padding.normal
                                y: Appearance.padding.normal * 0.625
                                room: bubble.room
                                detached: root.detached
                                textSize: root.textSize
                                message: entry.modelData.mine ? entry.modelData.message : ({})
                                linkColour: root.linkColour
                                onAsked: (at, x, y) => root.openMessage(mineMessage.message, at, x, y)
                                onTyped: text => root.typeOn(text)
                                onViewed: (files, file) => root.showImages(files, file)
                            }
                        }

                        DiabloTile {
                            id: tile

                            visible: !entry.modelData.mine
                            width: chat.width
                            name: entry.modelData.name
                            offline: entry.modelData.offline
                            worn: entry.worn
                            joinedAbove: Logic.joined(root.turns, entry.index)
                            joinedBelow: entry.joinedBelow

                            DiabloMessage {
                                room: tile.room
                                detached: root.detached
                                textSize: root.textSize
                                message: entry.modelData.mine ? ({}) : entry.modelData.message
                                worn: entry.worn
                                linkColour: root.linkColour
                                onAsked: (at, x, y) => root.openMessage(entry.modelData.message, at, x, y)
                                onTyped: text => root.typeOn(text)
                                onReached: (at, top, bottom) => root.keepInView(at, top, bottom)
                                onViewed: (files, file) => root.showImages(files, file)
                            }
                        }

                        DiabloActions {
                            id: actions

                            x: entry.modelData.mine ? 0 : Appearance.padding.card
                            y: entry.modelData.mine ? bubble.y + bubble.height + Appearance.padding.small : tile.height + Appearance.padding.hair
                            width: chat.width - x
                            mirrored: entry.modelData.mine
                            message: entry.modelData.message
                            worn: entry.worn
                            onReplies: root.replyTo(entry.modelData.message)
                        }
                    }
                }
            }

            Repeater {
                model: Diablo.spoken.length

                DiabloSpoken {
                    required property int index

                    width: chat.width
                    words: Diablo.spoken[index]?.text ?? ""
                    detached: root.detached
                    textSize: root.textSize
                }
            }

            DiabloTile {
                id: aloud

                readonly property var voice: Diablo.voiceId ? null : Diablo.voice

                visible: !!aloud.voice
                width: chat.width
                name: aloud.voice?.who ?? ""
                worn: root.colourOf(aloud.voice?.who ?? "Diablo")
                joinedAbove: aloud.visible && !Diablo.spoken.length && root.turns[root.turns.length - 1]?.name === aloud.name

                DiabloMessage {
                    room: aloud.room
                    textSize: root.textSize
                    message: ({
                            text: aloud.voice?.text ?? ""
                        })
                    worn: aloud.worn
                    voice: aloud.voice
                    onTyped: text => root.typeOn(text)
                    onReached: (at, top, bottom) => root.keepInView(at, top, bottom)
                }
            }

            Item {
                visible: !!Diablo.error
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
                    font.family: Diablo.family
                    font.pixelSize: Appearance.font.size.normal
                    color: Appearance.colour.alarm
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    ScrollBar {
        anchors.right: scroller.right
        anchors.top: scroller.top
        anchors.bottom: scroller.bottom
        flick: scroller
        onGrabbed: {
            wheel.stop();
            scroller.pinned = false;
            root.followsVoice = false;
        }
        onReleased: scroller.settle()
    }

    Button {
        Accessible.name: "Jump to latest"

        anchors.right: live.right
        anchors.bottom: scroller.bottom
        anchors.bottomMargin: Appearance.padding.normal
        visible: !scroller.pinned && scroller.contentY < scroller.contentHeight - scroller.height - 2
        icon: "arrow_downward"
        size: 0
        onClicked: scroller.follow()
    }

    DiabloLive {
        id: live

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.column - Appearance.padding.normal * 2
        anchors.bottom: composer.top
        anchors.bottomMargin: Appearance.padding.normal
        colourOf: root.colourOf
        detached: root.detached
        onMoved: root.move()
    }

    Item {
        id: composer

        readonly property real padY: Appearance.padding.normal * 0.75
        readonly property real inset: Appearance.padding.normal

        anchors.horizontalCenter: parent.horizontalCenter
        width: root.column
        anchors.bottom: footer.top
        anchors.bottomMargin: Appearance.padding.normal
        readonly property real beside: composer.width - composer.padY * 2 - attach.width - speaker.width - sendButton.width - Appearance.padding.small * 3
        readonly property bool stacked: Diablo.tiles.length > 0 || input.tall || input.across + 4 > composer.beside
        readonly property real fieldHeight: Math.ceil(input.contentHeight / input.lineCount) * Math.min(root.tallest, input.lineCount)
        readonly property real topHeight: extras.visible ? extras.height + composer.padY : 0
        readonly property real edge: composer.stacked ? composer.padY * 1.5 : composer.padY
        readonly property real buttonsHeight: sendButton.height + composer.edge

        height: composer.topHeight + composer.edge + (composer.stacked ? composer.fieldHeight + Appearance.padding.normal + composer.buttonsHeight : Math.max(composer.buttonsHeight, composer.fieldHeight + composer.padY))

        SquircleRect {
            anchors.fill: parent
            radius: Math.min(composer.height / 2, Appearance.rounding.large * 1.2)
            color: input.activeFocus || dropping.containsDrag ? Appearance.colour.fillStrong : Appearance.colour.fill
            stroke: input.activeFocus || dropping.containsDrag ? Qt.alpha(root.voice, 0.5) : "transparent"
            strokeWidth: Appearance.stroke.line
        }

        Column {
            id: extras

            x: composer.padY * 1.5
            y: composer.padY * 1.5
            width: composer.width - composer.padY * 3
            visible: Diablo.tiles.length > 0 || !!Diablo.replyTo || !!Diablo.editing
            spacing: Appearance.padding.small

            Item {
                width: extras.width
                height: visible ? Math.max(modeText.implicitHeight, modeClose.height) : 0
                visible: !!Diablo.replyTo || !!Diablo.editing

                Icon {
                    id: modeIcon

                    anchors.verticalCenter: parent.verticalCenter
                    name: Diablo.editing ? "edit" : "reply"
                    color: Appearance.colour.textDim
                }

                StyledText {
                    id: modeText

                    anchors.left: modeIcon.right
                    anchors.leftMargin: Appearance.padding.small
                    anchors.right: modeClose.left
                    anchors.rightMargin: Appearance.padding.small
                    anchors.verticalCenter: parent.verticalCenter
                    text: Diablo.editing ? "Editing" : `${Diablo.replyTo?.speaker ?? ""}: ${Diablo.replyTo?.excerpt ?? ""}`
                    font.family: Diablo.family
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.size.small
                    color: Appearance.colour.textDim
                }

                Button {
                    id: modeClose

                    Accessible.name: Diablo.editing ? "Cancel edit" : "Cancel reply"

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "close"
                    size: 0
                    onClicked: {
                        root.dropMode();
                        root.takeFocus();
                    }
                }
            }

            DiabloTiles {
                width: extras.width
                onOpened: tile => root.viewTile(tile)
                onRemoved: tile => root.removeTile(tile)
            }
        }

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => {
                input.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        Button {
            id: attach

            Accessible.name: "Attach file"

            anchors.left: parent.left
            anchors.leftMargin: composer.edge
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.edge
            icon: "add"
            size: 0
            interactive: Diablo.online && Diablo.roomForFiles
            onClicked: root.attachFile()
        }

        DiabloRecipient {
            id: speaker

            anchors.left: attach.right
            anchors.leftMargin: Appearance.padding.small
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.edge
            recipient: root.recipient
            colourOf: root.colourOf
            onPicked: name => root.address(name)
        }

        Flickable {
            id: field

            x: composer.stacked ? extras.x : speaker.x + speaker.width + Appearance.padding.small
            y: composer.topHeight + composer.edge
            width: composer.stacked ? extras.width : composer.beside
            height: composer.height - y - (composer.stacked ? Appearance.padding.normal + composer.buttonsHeight : composer.padY)
            clip: true
            contentWidth: width
            contentHeight: input.contentHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: input.contentHeight > field.height
            onHeightChanged: field.reveal()

            function reveal(): void {
                const at = input.cursorRectangle;
                if (at.y < field.contentY)
                    field.contentY = at.y;
                else if (at.y + at.height > field.contentY + field.height)
                    field.contentY = at.y + at.height - field.height;
            }

            WheelStep {
                flick: field
            }

            DiabloInput {
                id: input

                Accessible.name: inputHint.text

                width: field.width
                height: Math.max(field.height, contentHeight)
                verticalAlignment: TextEdit.AlignVCenter
                files: Diablo.pool.filter(t => t.linked)
                font.family: Diablo.family
                font.pixelSize: root.textSize
                color: Appearance.colour.text
                selectionColor: Qt.alpha(root.voice, 0.35)
                selectedTextColor: Appearance.colour.text
                linkColour: root.linkColour

                Component.onCompleted: input.load(Diablo.draft)
                onWordsChanged: Diablo.draft = input.words
                onOpened: tile => root.viewTile(tile)

                Connections {
                    target: Diablo

                    function onDraftChanged(): void {
                        input.load(Diablo.draft);
                    }
                }

                onCursorRectangleChanged: field.reveal()

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (!root.dropMode())
                            root.escaped();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_K && (event.modifiers & Qt.ControlModifier)) {
                        root.openActions();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_V && (event.modifiers & Qt.ControlModifier) && Diablo.online) {
                        Diablo.paste(paths => paths.length ? root.attachAll(paths) : input.pasteWords());
                        event.accepted = true;
                    } else if (event.matches(StandardKey.Paste)) {
                        input.pasteWords();
                        event.accepted = true;
                    } else if (input.claims(event)) {
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up && input.empty && !Diablo.waiting) {
                        const last = Logic.lastMine(Diablo.messages);
                        if (last)
                            root.startEdit(last);
                        event.accepted = !!last;
                    } else if (Logic.sends(event.key, event.modifiers)) {
                        root.send();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                        root.switchSpeaker();
                        event.accepted = true;
                    }
                }

                StyledText {
                    id: inputHint

                    Accessible.ignored: true

                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.empty && !input.inputMethodComposing
                    width: parent.width
                    elide: Text.ElideRight
                    text: Diablo.editing ? "Edit message" : Diablo.offline ? "Message Diablo offline" : `Message ${root.recipient}`.trim()
                    font.family: Diablo.family
                    font.pixelSize: root.textSize
                    color: Appearance.colour.textFaint
                }
            }
        }

        Button {
            id: sendButton

            Accessible.name: sendButton.stops ? "Stop" : Diablo.editing ? "Save" : "Send"

            readonly property bool stops: Diablo.waiting && !root.canSend

            anchors.right: parent.right
            anchors.rightMargin: composer.edge
            anchors.bottom: parent.bottom
            anchors.bottomMargin: composer.edge
            icon: sendButton.stops ? "stop" : Diablo.editing ? "check" : "arrow_upward"
            style: root.canSend ? "accent" : "plate"
            paint: root.canSend && root.recipient ? root.voice : undefined
            size: 0
            interactive: root.canSend || Diablo.waiting
            onClicked: sendButton.stops ? Diablo.stop() : root.send()
        }
    }

    readonly property bool prompted: Prompts.activeIn(root.QsWindow.window)

    onPromptedChanged: if (root.prompted)
        viewer.active = false

    Loader {
        id: viewer

        property var files: []
        property int index: 0

        parent: root.Window.contentItem
        anchors.fill: parent
        z: 1000
        active: false
        sourceComponent: DiabloViewer {
            files: viewer.files
            index: viewer.index
            onClosed: {
                viewer.active = false;
                input.forceActiveFocus();
            }
        }
    }

    PageFooter {
        id: footer

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.column
        family: Diablo.family
        icon: Diablo.offline ? "cloud_off" : Diablo.modes[0].icon
        title: Diablo.offline ? `Offline · ${Logic.freshness(Diablo.snapshot.made, root.now)}` : Diablo.modes.map(m => m.label).join(" · ")
        primary: root.canSend ? "Send" : ""
        onPrimed: root.send()
        onAsked: root.openActions()
    }
}
