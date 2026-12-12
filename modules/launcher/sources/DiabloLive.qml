pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.controls
import qs.services
import "../../../services/diablo.js" as Logic

Item {
    id: root

    required property var colourOf
    property bool detached: false
    property real now: Date.now()

    signal moved

    readonly property bool busy: Diablo.speakers.some(s => s.busy)

    implicitHeight: Math.max(people.implicitHeight, move.height)

    onBusyChanged: root.now = Date.now()

    Timer {
        interval: 1000
        repeat: true
        running: root.busy
        onTriggered: root.now = Date.now()
    }

    TextMetrics {
        id: longest

        font.family: Diablo.family
        font.pixelSize: Appearance.font.size.small
        font.weight: Font.DemiBold
        text: "Diablo"
    }

    Column {
        id: people

        anchors.left: parent.left
        anchors.right: move.left
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(Appearance.padding.small / 2)

        Repeater {
            model: 2

            delegate: Item {
                id: person

                required property int index
                readonly property var live: Diablo.speakers[person.index]
                readonly property color worn: root.colourOf(person.live.who)
                readonly property bool resting: !person.live.busy && !["listening", "speaking", "dictating"].includes(person.live.state)
                readonly property string ran: person.live.busy ? Logic.lasted(person.live.since, Math.max(root.now, person.live.since)) : ""

                width: people.width
                height: state.implicitHeight

                Item {
                    id: mark

                    width: Appearance.icon.normal * 1.4
                    height: parent.height

                    DiabloDots {
                        id: dots

                        anchors.centerIn: parent
                        dot: 6
                        colour: person.worn
                        running: visible
                        visible: person.live.busy && person.live.state !== "speaking" && person.live.state !== "listening"
                    }

                    Icon {
                        anchors.centerIn: parent
                        visible: !dots.visible
                        name: Logic.stateIcon(person.live.state)
                        size: Appearance.icon.small
                        color: person.resting ? Appearance.colour.textFaint : person.worn
                    }
                }

                StyledText {
                    id: who

                    anchors.left: mark.right
                    anchors.leftMargin: Appearance.padding.small
                    width: Math.ceil(longest.advanceWidth)
                    text: person.live.who
                    font.family: Diablo.family
                    font.pixelSize: Appearance.font.size.small
                    font.weight: Font.DemiBold
                    color: person.worn
                    opacity: person.resting ? 0.65 : 1
                }

                StyledText {
                    id: state

                    anchors.left: who.right
                    anchors.leftMargin: Appearance.padding.normal
                    text: person.live.tool || !person.ran ? person.live.state : `${person.live.state} · ${person.ran}`
                    font.family: Diablo.family
                    font.pixelSize: Appearance.font.size.small
                    font.features: ({
                            tnum: 1
                        })
                    color: person.resting ? Appearance.colour.textFaint : Appearance.colour.textDim
                }

                StyledText {
                    anchors.left: state.right
                    anchors.leftMargin: Appearance.padding.large
                    anchors.right: parent.right
                    elide: Text.ElideRight
                    text: !person.live.tool ? "" : person.ran ? `${person.live.tool} · ${person.ran}` : person.live.tool
                    font.family: Diablo.family
                    font.pixelSize: Appearance.font.size.small
                    font.features: ({
                            tnum: 1
                        })
                    color: Appearance.colour.text
                }
            }
        }
    }

    Button {
        id: move

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.detached || !Diablo.sidebar
        width: visible ? implicitWidth : 0
        icon: root.detached ? "bar_chart" : "open_in_new"
        text: root.detached ? "Usage" : "Detach"
        family: Diablo.family
        size: 0
        onClicked: root.detached ? Diablo.sidebar = true : root.moved()
    }
}
