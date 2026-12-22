import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    property double since: Date.now()
    property real room: 400

    readonly property var toast: SettingsView.toast
    readonly property var change: {
        const last = SettingsState.changes[0];
        return last && last.t >= root.since ? last : null;
    }
    readonly property bool shown: !!root.toast || !!root.change
    readonly property string text: root.toast ? root.toast.text : root.change ? `${root.change.label}: ${root.change.from} to ${root.change.to}` : ""
    readonly property string action: root.toast ? root.toast.action?.label ?? "" : root.change ? "Undo" : ""

    implicitHeight: 44
    implicitWidth: Math.min(root.room, words.implicitWidth + 16 + (button.visible ? button.width + 12 : 12) + 6)
    visible: root.shown

    function act(): void {
        if (root.toast) {
            const action = root.toast.action;
            SettingsView.clearToast();
            action.run();
        } else {
            SettingsState.undo(0);
        }
    }

    onToastChanged: if (root.toast)
        hold.restart()

    Timer {
        id: hold

        interval: root.toast?.action ? 6000 : 3200
        onTriggered: SettingsView.clearToast()
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered)
                hold.stop();
            else if (root.toast)
                hold.restart();
        }
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.paper, 0.1)
    }

    StyledText {
        id: words

        x: 16
        width: root.width - x - (button.visible ? button.width + 18 : 12)
        anchors.verticalCenter: parent.verticalCenter
        text: root.text.charAt(0).toUpperCase() + root.text.slice(1)
        elide: Text.ElideRight
    }

    SquircleRect {
        id: button

        Accessible.role: Accessible.Button
        Accessible.name: label.text
        Accessible.onPressAction: root.act()

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: root.action !== ""
        width: label.implicitWidth + 24
        height: 32
        radius: Appearance.rounding.normal * 0.7
        color: press.containsMouse ? Appearance.colour.chosen : Appearance.colour.fillStrong

        StyledText {
            id: label

            Accessible.ignored: true
            anchors.centerIn: parent
            text: root.action.charAt(0).toUpperCase() + root.action.slice(1)
            font.weight: Font.DemiBold
            color: press.containsMouse ? Appearance.colour.onChosen : Appearance.colour.text
        }

        MouseArea {
            id: press

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.act()
        }
    }
}
