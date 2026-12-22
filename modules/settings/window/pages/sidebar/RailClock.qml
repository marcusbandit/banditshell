import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Column {
    id: root

    property color ink: Appearance.colour.text
    property real size: Appearance.font.size.normal
    property real small: Appearance.font.size.small
    property bool wide: false

    readonly property string clock: SettingsState.v("sbClock")
    readonly property string date: SettingsState.v("sbDate")
    readonly property bool upright: root.wide || root.clock === "stacked"
    readonly property real time: root.size * (!root.wide && SettingsState.v("sbClockSize") === "large" ? 1.4 : 1)
    readonly property bool dated: !root.wide && root.clock !== "off" && root.date !== "off"

    spacing: root.size * 0.5

    component Turned: Item {
        property alias text: words.text
        property alias size: words.font.pixelSize
        property alias color: words.color

        anchors.horizontalCenter: parent.horizontalCenter
        width: words.implicitHeight
        height: words.implicitWidth

        StyledText {
            id: words

            Accessible.ignored: true
            anchors.centerIn: parent
            rotation: -90
        }
    }

    component Upright: StyledText {
        Accessible.ignored: true
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.clock !== "off" && root.upright

        Upright {
            text: "10"
            font.pixelSize: root.time
            color: root.ink
        }

        Upright {
            text: "09"
            font.pixelSize: root.time
            color: root.ink
        }
    }

    Turned {
        visible: root.clock !== "off" && !root.upright
        text: "10:09"
        size: root.time
        color: root.ink
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.dated && root.upright

        Upright {
            text: "14"
            font.pixelSize: root.small
            color: Qt.alpha(root.ink, 0.6)
        }

        Upright {
            visible: root.date !== "day"
            text: "OCT"
            font.pixelSize: root.small
            color: Qt.alpha(root.ink, 0.6)
        }
    }

    Turned {
        visible: root.dated && !root.upright
        text: root.date === "day" ? "14" : "14 OCT"
        size: root.small
        color: Qt.alpha(root.ink, 0.6)
    }
}
