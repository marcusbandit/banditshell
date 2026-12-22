pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.components
import qs.components.blob
import qs.services
import "../../components/font-axes.js" as FontAxes
import "../../services/lock-picture.js" as LockPicture

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: "Lock screen"

    property bool active: true

    property string output: ""

    property int typed: Lock.typed

    property bool opening: Lock.opening

    property bool failed: Lock.failed

    property bool bloom: Lock.seeingThrough

    property bool awake: Lock.awake

    property bool looking: Lock.looking

    property bool granted: Lock.granted

    property real waitLeft: Lock.waitLeft

    property bool faceReady: Lock.faceReady

    property string tabStyle: Config.values.lock.tab

    property string powerPlace: Config.values.lock.power

    readonly property bool tabOn: root.tabStyle === "dots" || root.tabStyle === "ticks"

    readonly property real edgeOut: 4

    readonly property real hidden: Appearance.rounding.large * 2 + root.edgeOut + Appearance.sizes.melt

    readonly property real powerPad: Appearance.padding.normal

    readonly property real rested: 1 - presence.value

    property point cursor: Qt.point(-100000, -100000)

    readonly property string family: Appearance.font.lock

    property string shownStatus: ""

    onStatusChanged: if (root.status !== "")
        root.shownStatus = root.status

    property string status: {
        if (Lock.waiting)
            return `try again in ${Lock.waitSeconds} s`;
        if (root.failed && Lock.message && root.typed === 0)
            return Lock.message;
        if (Keymap.capsLock)
            return "caps lock is on";
        return "";
    }

    readonly property bool warning: Lock.waiting || (root.failed && root.typed === 0)

    readonly property bool hardware: GraphicsInfo.api !== GraphicsInfo.Software

    readonly property real releaseAt: 0.03

    readonly property real contentIn: Math.max(0, (cover.value - 0.55) / 0.45)

    readonly property real veil: root.opening ? 1 : cover.value

    readonly property real digitHeight: Math.max(40, Math.min(160, Math.round(Math.min(root.width, root.height) * Appearance.sizes.lockClockShare)))

    readonly property real overscan: 64

    property real seed: Math.random() * Math.PI * 2

    property bool dozing: false

    readonly property int dozeAfter: 60 * 1000

    readonly property int rotateEvery: 10 * 60 * 1000

    property int turn: 0

    property bool turning: false

    readonly property string desktopPicture: Wallpaper.currentOn(root.output)

    readonly property var pictures: {
        const fitted = Wallpaper.fittedFor(Wallpaper.screenAspect(root.output));
        return (fitted.length ? fitted : Wallpaper.available).filter(p => Wallpaper.faceOf(p) !== "");
    }

    readonly property string shownPicture: LockPicture.pictureAt(root.pictures, root.desktopPicture, root.turn)

    onAwakeChanged: if (root.awake)
        root.dozing = false

    Timer {
        interval: Math.max(1000, root.dozeAfter - Lock.restAfter)
        running: root.active && !root.awake && !root.dozing
        onTriggered: root.dozing = true
    }

    Timer {
        interval: root.rotateEvery
        repeat: true
        running: root.active && root.pictures.length > 1
        onTriggered: root.turning = true
    }

    Follow {
        id: doze

        target: root.dozing ? 1 : 0
        speed: Appearance.animation.railSpeed * 0.15
        epsilon: 0.002
    }

    Follow {
        id: swap

        target: root.turning || (root.turn > 0 && picture.status === Image.Loading) ? 1 : 0
        speed: Appearance.animation.revealSpeed * 0.15
        epsilon: 0.002
        onValueChanged: if (swap.value === 1 && root.turning) {
            root.turn += 1;
            root.turning = false;
        }
    }

    function send(marks: int): void {
        field.send(marks);
        scattered.target = 0;
        scattered.snap();
        alarmed.target = 0;
        alarmed.snap();
    }

    function place(): void {
        if (root.active && !root.opening && (!root.bloom || Lock.sleeping))
            cover.value = 1;
    }

    function refuse(): void {
        alarmed.target = 1;
        scattered.target = 1;
    }

    function flash(): void {
        missed.target = 1;
        missing.restart();
    }

    onTypedChanged: if (root.typed > 0)
        alarmed.target = 0

    Connections {
        target: Lock

        function onSent(marks: int): void {
            root.send(marks);
        }

        function onRefused(): void {
            root.refuse();
        }

        function onUnseen(): void {
            root.flash();
        }

        function onSleepingChanged(): void {
            if (Lock.sleeping)
                Qt.callLater(root.place);
        }
    }

    readonly property real restingY: root.height * 0.46 - field.y - field.height / 2
    readonly property real floorY: root.powerPlace === "edge" ? power.y - Appearance.padding.large : root.height - Appearance.padding.huge
    readonly property real clearingY: root.floorY - (info.y + info.reach)
    readonly property real ceilingY: root.tabOn ? tab.height + Appearance.padding.large : Appearance.padding.huge

    Follow {
        id: lift

        target: Math.max(root.ceilingY, Math.min(root.restingY, root.clearingY))
        speed: Appearance.animation.trackSpeed * 0.5
        Component.onCompleted: lift.snap()
    }

    Follow {
        id: telling

        target: root.status !== "" ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.004
    }

    Follow {
        id: presence

        target: root.awake ? 1 : 0
        speed: root.awake ? Appearance.animation.revealSpeed * 0.5 : Appearance.animation.railSpeed * 0.3
        epsilon: 0.002
    }

    Follow {
        id: cover

        target: root.active && !(root.opening && gathered.value > 0.6) ? 1 : 0
        speed: root.opening ? Appearance.sizes.lockReveal * 1.4 : Appearance.sizes.lockReveal
        epsilon: 0.001
        onValueChanged: if (cover.value > root.releaseAt)
            root.armed = true
    }

    Follow {
        id: gathered

        target: root.opening ? 1 : 0
        speed: Appearance.animation.trackSpeed
        epsilon: 0.002
    }

    Follow {
        id: scattered

        speed: Appearance.animation.trackSpeed * 0.6
        epsilon: 0.002
    }

    Follow {
        id: alarmed

        speed: Appearance.animation.revealSpeed
        epsilon: 0.002
    }

    Follow {
        id: missed

        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
    }

    Timer {
        id: missing

        interval: 700
        onTriggered: missed.target = 0
    }

    Follow {
        id: edgesOut

        target: root.contentIn > 0.5 && !(root.opening && gathered.value > 0.3) ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: Appearance.animation.fadeEpsilon
    }

    property bool armed: false

    readonly property bool sealed: cover.value === 1
    readonly property bool gone: root.armed && root.opening && cover.value <= root.releaseAt

    onSealedChanged: if (root.sealed)
        Lock.covered()
    onOpeningChanged: if (!root.opening && root.sealed)
        Lock.covered()
    onActiveChanged: {
        if (root.active) {
            root.turn = 0;
            root.turning = false;
            root.dozing = false;
        }
        root.place();
    }
    onGoneChanged: if (root.gone)
        Qt.callLater(Lock.opened)

    Connections {
        target: root.Window.window

        function onSceneGraphError(error, message): void {
            console.warn(`LockFace: scene graph error (${error}): ${message}`);
            Lock.markBroken();
        }
    }

    Component.onCompleted: {
        root.place();
        keys.forceActiveFocus();
        Keymap.refresh();
        Weather.refresh();
    }

    Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: root.active
        onTriggered: Weather.refresh()
    }

    WallClock {
        id: clock

        precision: WallClock.Minutes
    }

    Item {
        id: scene

        anchors.fill: parent

        visible: cover.value > 0
        opacity: root.hardware ? 1 : cover.value

        layer.enabled: root.hardware && cover.value < 1
        layer.effect: RevealMask {
            progress: cover.value
            aspect: scene.width / Math.max(1, scene.height)
            origin: Qt.point((stack.x + field.x + field.width / 2) / Math.max(1, scene.width), (stack.y + field.y + field.height / 2) / Math.max(1, scene.height))
            seed: root.seed
            softness: 0.08
        }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colour.ink
        }

        Item {
            id: paper

            anchors.fill: parent
            anchors.margins: -root.overscan
            layer.enabled: picture.status === Image.Ready
            visible: false

            CoverImage {
                id: picture

                focusPoint: Wallpaper.focusOn(root.output, root.shownPicture)
                source: Wallpaper.enabled && root.width > 0 ? Wallpaper.faceOf(root.shownPicture) : ""
                asynchronous: true

                sourceSize.width: Math.round(paper.width * Screen.devicePixelRatio)
                sourceSize.height: Math.round(paper.height * Screen.devicePixelRatio)
            }
        }

        MultiEffect {
            anchors.fill: paper
            source: paper
            visible: picture.status === Image.Ready

            blurEnabled: true
            blurMax: 64
            blur: root.veil * Appearance.sizes.lockBlur
            saturation: -root.veil * Appearance.sizes.lockDesaturate
            autoPaddingEnabled: false
        }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colour.ink
            opacity: root.veil * Math.min(1, Appearance.sizes.lockDim * 0.6 + root.rested * 0.25 + doze.value * 0.12 + (Appearance.light ? 0.2 : 0))
        }

        Rectangle {
            anchors.fill: parent
            color: Appearance.colour.ink
            opacity: swap.value
            visible: swap.value > 0
        }

        BlobField {
            id: edges

            readonly property var tabBlob: root.tabOn && edgesOut.value > 0.001 ? {
                x: (root.width - tab.width) / 2,
                y: -root.hidden,
                w: tab.width,
                h: root.hidden + edgesOut.value * tab.height,
                radius: Appearance.rounding.large
            } : null

            readonly property var powerBlob: root.powerPlace === "tab" && edgesOut.value > 0.001 ? {
                x: power.x - root.powerPad,
                y: root.height - edgesOut.value * (power.height + root.powerPad * 2),
                w: power.width + root.powerPad * 2,
                h: root.hidden + edgesOut.value * (power.height + root.powerPad * 2),
                radius: power.bubble / 2 + root.powerPad
            } : null

            anchors.fill: parent
            visible: edges.panels.length > 0

            panels: [edges.tabBlob, edges.powerBlob].filter(blob => blob !== null)
            content: Qt.vector4d(-root.width, -root.edgeOut, root.width * 3, root.height + root.edgeOut * 2)
            gap: 0
            band: 0
            frameOn: 0
        }

        LockTab {
            id: tab

            x: (root.width - tab.width) / 2
            y: (edgesOut.value - 1) * tab.height
            width: implicitWidth
            height: implicitHeight
            visible: root.tabOn && edgesOut.value > 0.01

            style: root.tabStyle
            looking: root.looking
            granted: root.granted
            canLook: root.faceReady && !root.granted
            alarm: Math.max(alarmed.value, missed.value)
            waitLeft: root.waitLeft
            presence: presence.value

            onAsked: Lock.look(true)
        }

        Column {
            id: stack

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(lift.value)

            width: Math.max(Appearance.sizes.lockField, time.implicitWidth)
            opacity: 1 - doze.value * 0.2

            Item {
                width: parent.width
                height: words.height
                opacity: root.contentIn

                Column {
                    id: words

                    width: parent.width
                    y: (1 - root.contentIn) * Appearance.padding.large
                    spacing: Appearance.padding.normal

                    LockClock {
                        id: time

                        anchors.horizontalCenter: parent.horizontalCenter
                        width: implicitWidth
                        height: implicitHeight

                        hours: TimeFormat.hourPart(clock.date)
                        minutes: TimeFormat.minutePart(clock.date)
                        suffix: TimeFormat.clock24 ? "" : clock.date.getHours() < 12 ? "am" : "pm"
                        stacked: Appearance.sizes.lockClockStacked
                        size: Math.round(root.digitHeight / 0.73)
                        family: root.family
                        presence: presence.value
                        hollow: doze.value
                        opacity: 0.6 + 0.4 * presence.value
                    }

                    Text {
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                        anchors.horizontalCenter: parent.horizontalCenter
                        opacity: 0.6 + 0.4 * presence.value

                        text: TimeFormat.dateText(clock.date, "headline")
                        color: Appearance.colour.textDim
                        font.family: root.family
                        font.pixelSize: Appearance.font.size.small
                        font.variableAxes: ({ "wght": FontAxes.between(300, 460, presence.value) })
                        renderType: Text.NativeRendering
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: Weather.ready
                        spacing: Appearance.padding.small
                        opacity: 0.6 + 0.4 * presence.value

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: Weather.icon
                            size: Math.round(Appearance.font.size.small * 1.1)
                            fill: 1
                            color: Appearance.colour.textDim
                        }

                        Text {
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                            anchors.verticalCenter: parent.verticalCenter
                            text: Weather.temperature
                            color: Appearance.colour.textDim
                            font.family: root.family
                            font.pixelSize: Appearance.font.size.small
                            font.variableAxes: ({ "wght": 600 })
                            font.features: ({ "tnum": 1 })
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                            anchors.verticalCenter: parent.verticalCenter
                            text: Weather.summary.toLowerCase()
                            color: Appearance.colour.textFaint
                            font.family: root.family
                            font.pixelSize: Appearance.font.size.small
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }

            Item {
                width: 1
                height: Appearance.padding.huge * 1.5
            }

            LockField {
                id: field

                anchors.horizontalCenter: parent.horizontalCenter
                opacity: 0.45 + 0.55 * presence.value
                width: Appearance.sizes.lockField

                family: root.family
                typed: root.typed
                gather: gathered.value
                scatter: scattered.value
                alarm: alarmed.value
                waiting: Lock.waiting
            }

            Item {
                width: 1
                height: Appearance.padding.normal
            }

            Text {
                Accessible.role: Accessible.StaticText
                Accessible.name: root.status
                Accessible.ignored: root.status === ""
                width: parent.width
                height: Appearance.font.line.small
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                opacity: root.contentIn * telling.value

                text: root.shownStatus
                color: root.warning ? Appearance.colour.alarm : Appearance.colour.textDim
                font.family: root.family
                font.pixelSize: Appearance.font.size.small
                font.variableAxes: ({ "wght": 500 })
                renderType: Text.NativeRendering
            }

            Item {
                width: 1
                height: Appearance.padding.huge
            }

            LockInfo {
                id: info

                anchors.horizontalCenter: parent.horizontalCenter
                family: root.family
                watched: root.sealed
                opacity: root.contentIn * (0.5 + 0.5 * presence.value)
            }
        }

        LockPower {
            id: power

            x: {
                if (root.powerPlace === "edge")
                    return (root.width - power.width) / 2;
                return Appearance.padding.huge + (root.powerPlace === "tab" ? root.powerPad : 0);
            }
            y: {
                if (root.powerPlace === "edge")
                    return root.height - Appearance.padding.huge * 2 - power.height;
                if (root.powerPlace === "tab")
                    return root.height - root.powerPad - power.height + (1 - edgesOut.value) * (power.height + root.powerPad * 2);
                return root.height - Appearance.padding.huge - power.height;
            }
            width: implicitWidth
            height: implicitHeight

            family: root.family
            placement: root.powerPlace
            open: root.awake && root.cursor.y > root.height - Appearance.padding.huge * 6
            opacity: root.contentIn * (root.powerPlace === "edge" ? 1 : 0.6 + 0.4 * presence.value)
        }
    }

    HoverHandler {
        id: hovering

        onPointChanged: {
            Lock.stir();
            root.cursor = hovering.point.position;
        }
    }

    PointHandler {
        id: touching

        onActiveChanged: if (touching.active) {
            Lock.stir();
            root.cursor = touching.point.position;
        }
    }

    WheelHandler {
        onWheel: Lock.stir()
    }

    Item {
        id: keys

        anchors.fill: parent
        focus: true

        readonly property bool surfaceActive: keys.Window.active
        onSurfaceActiveChanged: if (keys.surfaceActive)
            keys.forceActiveFocus()

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Lock.enter();
            else if (event.key === Qt.Key_Backspace)
                Lock.erase(!!(event.modifiers & Qt.ControlModifier));
            else if (event.key === Qt.Key_Escape)
                Lock.erase(true);
            else if (event.key === Qt.Key_CapsLock)
                Qt.callLater(Keymap.refresh);
            else if (event.text)
                Lock.type(event.text);
            event.accepted = true;
        }
    }
}
