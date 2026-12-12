import QtQuick
import qs.config
import qs.components
import qs.modules.controls
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    required property color worn
    property bool detached: false
    property real now: Date.now()

    signal moved

    readonly property var live: Diablo.live
    readonly property string ran: root.live.busy ? Logic.lasted(root.live.since, root.now) : ""
    readonly property bool resting: ["asleep", "idle", "off"].includes(root.live.state)

    implicitHeight: Math.max(move.height, state.implicitHeight)

    onLiveChanged: root.now = Date.now()

    Timer {
        interval: 1000
        repeat: true
        running: root.live.busy
        onTriggered: root.now = Date.now()
    }

    Item {
        id: mark

        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(dots.width, icon.width)
        height: parent.height

        DiabloDots {
            id: dots

            anchors.centerIn: parent
            dot: 6
            colour: root.worn
            running: visible
            visible: root.live.busy && root.live.state !== "speaking" && root.live.state !== "listening"
        }

        Icon {
            id: icon

            anchors.centerIn: parent
            visible: !dots.visible
            name: Logic.stateIcon(root.live.state)
            color: root.resting ? Appearance.colour.textFaint : root.worn
        }
    }

    StyledText {
        id: who

        anchors.left: mark.right
        anchors.leftMargin: Appearance.padding.small
        anchors.verticalCenter: parent.verticalCenter
        text: root.live.who
        font.pixelSize: Appearance.font.size.small
        font.weight: Font.DemiBold
        color: root.worn
    }

    StyledText {
        id: state

        anchors.left: who.right
        anchors.leftMargin: Appearance.padding.small
        anchors.verticalCenter: parent.verticalCenter
        text: root.live.tool || !root.ran ? root.live.state : `${root.live.state} · ${root.ran}`
        font.pixelSize: Appearance.font.size.small
        font.features: ({
                tnum: 1
            })
        color: root.resting ? Appearance.colour.textFaint : Appearance.colour.textDim
    }

    StyledText {
        anchors.left: state.right
        anchors.leftMargin: Appearance.padding.large
        anchors.right: move.left
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: !root.live.tool ? "" : root.ran ? `${root.live.tool} · ${root.ran}` : root.live.tool
        font.pixelSize: Appearance.font.size.small
        font.features: ({
                tnum: 1
            })
        color: Appearance.colour.text
    }

    Button {
        id: move

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.detached
        width: visible ? implicitWidth : 0
        icon: "open_in_new"
        size: 0
        onClicked: root.moved()
    }
}
