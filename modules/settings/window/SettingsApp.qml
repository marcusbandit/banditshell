pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

FocusScope {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: "Settings"

    property string screen: ""
    property real aspect: 16 / 9
    property size desk: Qt.size(root.width, root.height)

    readonly property bool narrow: root.width < 820
    readonly property real margin: root.narrow ? 12 : SettingsLook.margin
    readonly property real head: SettingsLook.head
    readonly property bool home: SettingsView.home
    readonly property bool part: SettingsView.part

    readonly property real foot: SettingsLook.foot
    readonly property real room: root.height - root.head - root.foot - root.margin
    readonly property bool beside: root.width >= 1360 && root.width > root.height * 1.25
    readonly property real shape: shaped.value
    readonly property real side: Math.min(SettingsLook.column, Math.max(600, root.width * 0.31))

    readonly property real shownHeight: {
        if (root.beside)
            return Math.min(root.room, 900, (root.width - root.margin * 3 - root.side) / root.shape);
        const wide = root.width - root.margin * 2;
        const left = root.room - root.margin - rows.lines * (SettingsLook.row + SettingsLook.gap);
        return Math.max(Math.min(SettingsLook.named, wide) / root.shape, Math.min(wide / root.shape * 1.3, wide / 1.6, left));
    }
    readonly property real shownWidth: root.beside ? root.shownHeight * root.shape : Math.min(root.width - root.margin * 2, root.shownHeight * root.shape)
    readonly property real spread: root.beside ? root.shownWidth + root.margin + root.side : root.width - root.margin * 2
    readonly property real edge: (root.width - root.spread) / 2

    readonly property rect far: Qt.rect(root.beside ? root.edge : (root.width - root.shownWidth) / 2, root.beside ? root.head + (Math.min(root.room, SettingsLook.tallest) - root.shownHeight) / 2 : root.head - homeScroll.contentY, root.shownWidth, root.shownHeight)
    readonly property real closeHeight: Math.min(root.room * 0.4, (root.width - root.margin * 2) / root.shape)
    readonly property rect close: root.beside ? root.far : Qt.rect((root.width - root.closeHeight * root.shape) / 2, root.head, root.closeHeight * root.shape, root.closeHeight)

    readonly property real near: nearing.value

    focus: true

    function mix(a: real, b: real): real {
        return a + (b - a) * root.near;
    }

    function back(): void {
        if (SettingsView.pin)
            SettingsView.unpin();
        else if (SettingsView.query)
            ask.leave();
        else if (!root.home)
            SettingsView.go("home");
    }

    Travel {
        id: shaped

        readonly property bool whole: SettingsView.current === "wallpaper"

        target: Math.max(shaped.whole ? 0.5 : 1.6, Math.min(shaped.whole ? 3.6 : 2.2, root.aspect))
        speed: Appearance.animation.travelSpeed * 0.65
        epsilon: 0.0005
        Component.onCompleted: shaped.snap()
    }

    Travel {
        id: nearing

        target: root.home ? 0 : 1
        speed: Appearance.animation.travelSpeed * 0.65
        epsilon: 0.0005
        Component.onCompleted: nearing.snap()
    }

    Keys.onPressed: event => {
        if (sheet.open) {
            event.accepted = sheet.key(event);
            return;
        }
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Back || event.key === Qt.Key_Left && (event.modifiers & Qt.AltModifier)) {
            root.back();
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier) || event.key === Qt.Key_Slash && !SettingsView.pin) {
            ask.take("");
            event.accepted = true;
            return;
        }
        if (chain.handle(event)) {
            event.accepted = true;
            return;
        }
        if (!SettingsView.pin && event.text.length === 1 && event.text > " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            ask.take(event.text);
            event.accepted = true;
        }
    }

    SettingsGlass {
        anchors.fill: parent
        screen: root.screen
        desk: root.desk
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.BackButton
        onPressed: mouse => {
            if (mouse.button === Qt.BackButton)
                root.back();
            else
                root.forceActiveFocus();
        }
    }

    Flickable {
        id: homeScroll

        y: 0
        width: root.width
        height: root.height - root.foot
        clip: true
        contentHeight: rows.y + rows.height + root.margin
        interactive: root.home
        boundsBehavior: Flickable.StopAtBounds
        visible: opacity > 0
        opacity: Math.max(0, 1 - gone.value * 2.4)

        WheelStep {
            flick: homeScroll
        }

        HomeRows {
            id: rows

            readonly property int lines: Math.ceil(rows.tiles.length / rows.columns)
            readonly property real spare: (root.beside ? root.room : root.room - root.shownHeight - root.margin) - (rows.lines - 1) * rows.spacing

            x: root.beside ? root.edge + root.shownWidth + root.margin : root.margin
            y: root.beside ? root.head : root.head + root.shownHeight + root.margin
            width: root.beside ? root.side : root.width - root.margin * 2
            rowHeight: Math.max(SettingsLook.row, Math.min(120, rows.spare / rows.lines))
            parts: root.width - root.margin * 2 < SettingsLook.named - 20
            enabled: root.home
            onPicked: place => SettingsView.go(place)
        }
    }

    Follow {
        id: gone

        target: root.home ? 0 : 1
        speed: Appearance.animation.revealSpeed
        epsilon: 0.002
        startsAtTarget: true
    }

    ScreenMap {
        id: picture

        x: root.mix(root.far.x, root.close.x)
        y: root.mix(root.far.y, root.close.y)
        width: root.mix(root.far.width, root.close.width)
        height: root.mix(root.far.height, root.close.height)
        aspect: root.aspect
        subject: root.home ? "" : SettingsView.current
        onPicked: part => SettingsView.go(part === SettingsView.current ? "home" : part)
        onCleared: SettingsView.go("home")
    }

    Binding {
        target: picture
        property: "pointed"
        value: results.part
        when: root.home && results.open
        restoreMode: Binding.RestoreNone
    }

    Loader {
        id: page

        property var place: SettingsView.place

        x: root.beside ? root.edge + root.shownWidth + root.margin : 0
        y: !root.beside ? root.close.y + root.close.height + root.margin : root.head
        width: root.beside ? root.side : root.width
        height: root.height - root.foot - y
        active: !root.home

        sourceComponent: PlacePage {
            place: page.place
            column: Math.min(page.width - (root.beside ? 0 : root.margin * 2), SettingsLook.column)
        }

        onPlaceChanged: {
            page.active = false;
            page.active = Qt.binding(() => !root.home);
            arrive.value = 0;
        }

        opacity: arrive.value

        Follow {
            id: arrive

            target: 1
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }
    }

    SettingsGlass {
        width: root.width
        height: root.head
        screen: root.screen
        desk: root.desk
        at: Qt.point((root.desk.width - root.width) / 2, (root.desk.height - root.height) / 2)
        visible: homeScroll.contentY > 0 && root.home
    }

    Item {
        id: bar

        width: root.width
        height: root.head

        readonly property real askWidth: root.narrow ? (root.width - root.margin * 2) - (backer.visible ? 52 : 0) : Math.min(620, root.width - 2 * Math.max(260, backer.width + root.margin * 2))

        MouseArea {
            id: backer

            Accessible.role: Accessible.Button
            Accessible.name: "Back"
            Accessible.onPressAction: SettingsView.go("home")

            x: root.margin
            anchors.verticalCenter: parent.verticalCenter
            width: 44
            height: 44
            visible: !root.home
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: SettingsView.go("home")

            SquircleRect {
                anchors.fill: parent
                pill: "object"
                rim: 1
                color: backer.containsMouse ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
            }

            Icon {
                anchors.centerIn: parent
                name: "arrow_back"
                size: SettingsLook.glyph
            }
        }

        AskField {
            id: ask

            x: root.narrow ? root.width - root.margin - width : (root.width - width) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: bar.askWidth
            onStepped: by => results.step(by)
            onAccepted: results.accept()
        }
    }

    SettingsFooter {
        width: root.width
        height: root.foot
        y: root.height - height
        margin: root.margin
        z: 5
    }

    MouseArea {
        Accessible.ignored: true
        anchors.fill: parent
        anchors.topMargin: root.head
        enabled: results.visible
        visible: enabled
        z: 6
        onPressed: ask.leave()
    }

    AskResults {
        id: results

        x: ask.x
        y: bar.height - 6
        z: 7
        width: ask.width
        tallest: root.height - root.foot - y - 24
    }

    PinDrawer {
        anchors.fill: parent
        z: 8
    }

    ActionSheet {
        id: sheet

        anchors.fill: parent
        z: 20
        onClosed: Qt.callLater(root.forceActiveFocus)
        Keys.onPressed: event => event.accepted = sheet.key(event)

        Connections {
            target: SettingsView

            function onCurrentChanged(): void {
                sheet.close();
            }

            function onMenuAsked(host: Item, x: real, y: real, actions: var, worn: int): void {
                const at = host.mapToItem(sheet, x, y);
                sheet.popup(at.x, at.y, actions, worn);
            }
        }
    }

    FocusChain {
        id: chain

        anchors.fill: parent
        scope: root.home ? homeScroll.contentItem : page.item?.contentItem ?? null
        holder: root
    }

    Connections {
        target: SettingsView

        function onCurrentChanged(): void {
            picture.pointed = "";
            root.forceActiveFocus();
        }
    }
}
