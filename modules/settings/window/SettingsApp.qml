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

    readonly property bool narrow: root.width < 820
    readonly property real margin: root.narrow ? 12 : 24
    readonly property real head: 76
    readonly property bool home: SettingsView.home
    readonly property bool part: SettingsView.part
    readonly property real paneWidth: Math.min(620, Math.max(420, root.width * 0.33))

    readonly property real inner: root.width - root.margin * 2
    readonly property real tallestPicture: Math.max(200, (root.height - root.head) * (root.narrow ? 0.4 : 0.52))
    readonly property bool beside: !root.narrow && root.inner / root.aspect > root.tallestPicture
    readonly property real farHeight: Math.min(root.tallestPicture, root.inner / root.aspect)
    readonly property real farWidth: Math.min(root.inner, root.farHeight * root.aspect)

    readonly property rect far: Qt.rect(root.margin + (root.narrow ? (root.inner - root.farWidth) / 2 : 0), root.head - homeScroll.contentY, root.farWidth, root.farHeight)
    readonly property rect close: root.narrow ? Qt.rect(root.margin, root.head, root.inner, (root.height - root.head) * 0.34) : Qt.rect(root.margin, root.head, root.inner - root.paneWidth - 20, root.height - root.head - root.margin)

    readonly property real near: nearing.value
    readonly property real away: leaving.value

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
        id: nearing

        target: root.part ? 1 : 0
        speed: Appearance.animation.travelSpeed * 0.65
        epsilon: 0.0005
        Component.onCompleted: nearing.snap()
    }

    Follow {
        id: leaving

        target: !root.home && !root.part ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.002
        startsAtTarget: true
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
        height: root.height
        contentHeight: tiles.y + tiles.height + root.margin
        interactive: root.home
        boundsBehavior: Flickable.StopAtBounds
        visible: opacity > 0
        opacity: Math.max(0, 1 - Math.max(root.near, root.away) * 2.4)

        WheelStep {
            flick: homeScroll
        }

        PartStrip {
            id: strip

            x: root.beside ? root.margin + root.farWidth + 16 : root.margin
            y: root.beside ? root.head : root.head + root.farHeight + 16
            width: root.beside ? root.inner - root.farWidth - 16 : root.inner
            height: root.beside ? root.farHeight : implicitHeight
            upright: root.beside
            pointed: picture.pointed
            enabled: root.home
            onHovered: part => picture.pointed = part
            onUnhovered: part => {
                if (picture.pointed === part)
                    picture.pointed = "";
            }
            onPicked: part => SettingsView.go(part)
        }

        ComputerTiles {
            id: tiles

            x: root.margin
            y: root.head + root.farHeight + 16 + (root.beside ? 0 : strip.height + 16)
            width: root.inner
            roomHeight: root.height - y - root.margin
            enabled: root.home
            onPicked: place => SettingsView.go(place)
        }
    }

    DesktopPicture {
        id: picture

        x: root.mix(root.far.x, root.close.x)
        y: root.mix(root.far.y, root.close.y)
        width: root.mix(root.far.width, root.close.width)
        height: root.mix(root.far.height, root.close.height)
        screen: root.screen
        aspect: root.aspect
        near: root.near
        subject: root.part ? SettingsView.current : ""
        opacity: 1 - root.away
        visible: opacity > 0
        enabled: root.home
        onPicked: part => SettingsView.go(part)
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

        x: root.part ? (root.narrow ? root.margin : root.width - root.margin - root.paneWidth) : 0
        y: root.part && root.narrow ? root.close.y + root.close.height + 12 : root.head
        width: root.part ? (root.narrow ? root.inner : root.paneWidth) : root.width
        height: root.height - y - (root.part ? root.margin : 0)
        active: !root.home

        sourceComponent: PlacePage {
            place: page.place
            column: root.part ? width : root.narrow ? root.inner : 760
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

    Rectangle {
        width: root.width
        height: root.head
        color: Appearance.colour.surfaceSolid
        visible: homeScroll.contentY > 0 && root.home
    }

    Item {
        id: bar

        width: root.width
        height: root.head

        readonly property real askWidth: root.narrow ? root.inner - (backer.visible ? 52 : 0) : Math.min(620, root.width - 2 * Math.max(260, backer.width + root.margin * 2))
        readonly property real sideRoom: (root.width - bar.askWidth) / 2 - root.margin - 16

        MouseArea {
            id: backer

            Accessible.role: Accessible.Button
            Accessible.name: "Back"
            Accessible.onPressAction: SettingsView.go("home")

            x: root.margin
            anchors.verticalCenter: parent.verticalCenter
            width: root.narrow ? 44 : backRow.implicitWidth + 14
            height: 44
            visible: !root.home
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: SettingsView.go("home")

            SquircleRect {
                anchors.fill: parent
                anchors.leftMargin: -8
                radius: Appearance.rounding.normal
                color: Appearance.colour.fill
                visible: backer.containsMouse
            }

            Row {
                id: backRow

                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "arrow_back"
                    size: Appearance.icon.normal * 1.2
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !root.narrow
                    text: SettingsView.title
                    font.pixelSize: Appearance.font.size.normal
                    font.weight: Font.Bold
                }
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

    UndoChip {
        x: root.narrow ? (root.width - width) / 2 : root.width - root.margin - width
        y: root.narrow ? root.height - height - 16 : (root.head - height) / 2
        room: root.narrow ? root.inner : bar.sideRoom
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
        tallest: root.height - y - 24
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
