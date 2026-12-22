import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

SettingsRowFrame {
    id: root

    property var row: ({})

    readonly property bool started: SettingsState.managerStarting === "started"
    readonly property bool starting: SettingsState.managerStarting === "starting"
    readonly property bool failed: SettingsState.managerStarting === "failed"

    width: parent ? parent.width : 0
    card: true
    interactive: false
    notice: !root.started && !root.failed
    icon: root.started ? "check_circle" : root.failed ? "warning" : "info"
    iconFill: root.started || root.failed ? 1 : 0
    iconColour: root.failed ? Appearance.colour.warning : Appearance.colour.text
    label: root.started ? "Started" : root.failed ? "Did not start" : root.starting ? "Starting NetworkManager" : Catalogue.sentence(SettingsState.networkMissing)
    detail: root.started ? "Restart the shell to use NetworkManager. Your open windows stay open." : root.failed ? `NetworkManager could not start: ${SettingsState.managerStartTrouble}. Its log may say why.` : SettingsState.managerStage === "install" ? SettingsState.managerInstall : ""
    detailColour: root.failed ? Appearance.colour.warning : Appearance.colour.textDim
    detailLines: 4
    Component.onCompleted: SettingsState.recheckManager()

    SettingsButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.started
        style: "accent"
        text: "Restart"
        onClicked: SettingsState.restartShell()
    }

    SettingsButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.failed
        text: "Open the log"
        onClicked: SettingsState.openManagerLog()
    }

    SettingsButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: SettingsState.managerStage === "start"
        interactive: !root.starting
        style: "accent"
        text: root.failed ? "Try again" : "Start"
        onClicked: SettingsState.startManager()
    }

    SettingsButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: SettingsState.managerStage === "install"
        text: "Copy command"
        onClicked: {
            Quickshell.clipboardText = SettingsState.managerInstall;
            SettingsView.drop("command copied", "content_copy");
        }
    }
}
