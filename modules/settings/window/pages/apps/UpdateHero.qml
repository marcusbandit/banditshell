import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window
import "../../../catalogue.js" as Catalogue
import "../../../places.js" as Places

PagePane {
    id: root

    readonly property var row: Places.rowFor("w:update")
    readonly property bool narrow: root.width < 520
    readonly property bool ready: Update.state === Update.available && !Update.checking
    readonly property bool takes: root.ready && !Update.paused && !Update.diverged
    readonly property bool bad: Update.state === Update.failed || Update.state === Update.rolledback
    readonly property bool looked: Update.checkedAt.getTime() > 0

    readonly property string icon: {
        if (Update.checking)
            return "sync";
        if (Update.busy)
            return "cloud_download";
        if (root.bad)
            return "sync_problem";
        if (root.ready)
            return "system_update_alt";
        return "check";
    }

    readonly property string facts: {
        if (Update.busy)
            return Update.phaseText;
        if (Update.state === Update.failed && Update.error)
            return Update.error;
        if (Update.resultPending && Update.resultText)
            return Update.resultText;
        return [Update.version, Update.paused ? `on ${Update.headBranch === "HEAD" ? "no branch" : Update.headBranch}` : "", root.looked ? `looked at ${TimeFormat.time(Update.checkedAt, false)}` : ""].filter(Boolean).join(", ");
    }

    joinedBottom: true

    SquircleRect {
        id: plate

        width: 64
        height: 64
        pill: "object"
        color: root.takes ? Appearance.colour.chosen : Appearance.colour.fillStrong
        rim: root.takes ? 0 : 1

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 32
            fill: 1
            color: root.takes ? SettingsLook.inkOn(Appearance.colour.chosen) : root.bad ? Appearance.colour.updateFailed : Appearance.colour.text
        }
    }

    Column {
        id: words

        x: plate.width + 20
        anchors.verticalCenter: root.narrow ? undefined : plate.verticalCenter
        y: Math.max(0, (plate.height - height) / 2)
        width: parent.width - x - (root.narrow ? 0 : action.width + 20)
        spacing: 4

        StyledText {
            width: parent.width
            text: Update.checking ? "Looking for updates" : Update.paused && !Update.busy && !root.bad ? "Updates are paused" : Update.headline
            wrapMode: Text.WordWrap
            font.pixelSize: Appearance.font.size.large
            font.weight: Font.Bold
        }

        StyledText {
            width: parent.width
            visible: text !== ""
            text: Catalogue.sentence(root.facts)
            wrapMode: Text.WordWrap
            color: Appearance.colour.textDim
        }
    }

    SettingsButton {
        id: action

        x: root.narrow ? 0 : parent.width - width
        y: root.narrow ? Math.max(plate.height, words.height) + 16 : (plate.height - height) / 2
        style: root.takes ? "accent" : "plate"
        size: 1
        icon: root.takes ? "download" : root.ready && Update.diverged ? "content_copy" : ""
        text: {
            if (Update.checking)
                return "Looking";
            if (Update.busy)
                return "Updating";
            if (root.takes)
                return Update.buttonText || "Update";
            if (root.ready && Update.diverged)
                return "Copy command";
            return "Look now";
        }
        interactive: !Update.checking && !Update.busy
        onClicked: {
            if (root.takes)
                return Update.apply();
            if (root.ready && Update.diverged) {
                Quickshell.execDetached(["wl-copy", "-n", "--", Update.pullCommand]);
                return SettingsView.drop("Command copied", "content_copy");
            }
            Update.check();
        }
    }

    StyledText {
        y: visible ? Math.max(plate.height, words.height) + 20 : 0
        width: parent.width
        visible: root.takes && !root.narrow && Update.summaryText !== ""
        height: visible ? implicitHeight : 0
        text: Update.summaryText
        wrapMode: Text.WordWrap
        maximumLineCount: 4
        elide: Text.ElideRight
        color: Appearance.colour.textDim
    }
}
