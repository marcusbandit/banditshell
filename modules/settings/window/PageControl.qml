import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue
import "../places.js" as Places

Item {
    id: root

    property string key: ""
    property var row: Places.rowFor(root.key)
    property string label: Catalogue.labelOf(root.row)
    property string said: Catalogue.sentence(String(root.held ?? Catalogue.show(root.row, root.value, SettingsState) ?? ""))
    property bool headed: true
    property real gap: Appearance.padding.small

    readonly property bool toggles: root.row.kind === "toggle"
    readonly property var value: SettingsState.v(root.key)
    readonly property var held: Catalogue.val(root.row.held, SettingsState) ?? null
    readonly property bool off: !!root.row.dis && !!root.row.dis(SettingsState)
    readonly property bool present: Catalogue.present(root.row, SettingsState) && Catalogue.present(root.row.group, SettingsState)
    readonly property bool changed: root.present && !root.off && root.held === null && SettingsState.offersReset(root.key)
    readonly property real flashAt: SettingsView.flash?.uid === root.row.uid ? SettingsView.flash.at : 0

    default property alias content: inside.data

    function set(value: var): void {
        SettingsState.set(root.key, value);
    }

    visible: root.present
    width: parent ? parent.width : 0
    implicitHeight: (root.headed ? head.height : 0) + (root.headed && inside.height > 0 ? root.gap : 0) + inside.height
    height: root.visible ? root.implicitHeight : 0

    onFlashAtChanged: if (root.flashAt > 0) {
        lit.target = 1;
        lit.snap();
        dim.restart();
    }

    Follow {
        id: lit

        speed: Appearance.animation.settleSpeed
        epsilon: Appearance.animation.fadeEpsilon
    }

    Timer {
        id: dim

        interval: 560
        onTriggered: lit.target = 0
    }

    SquircleRect {
        anchors.fill: parent
        anchors.margins: -10
        radius: Appearance.rounding.normal
        color: Qt.alpha(Appearance.colour.chosen, 0.22 * lit.value)
    }

    HoverHandler {
        id: hover
    }

    Item {
        id: head

        visible: root.headed
        width: parent.width
        height: 30
        opacity: root.off ? Appearance.opacity.disabled : 1

        StyledText {
            id: words

            Accessible.ignored: true
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, head.width - (root.toggles ? turn.width : worth.implicitWidth) - (root.changed ? 46 : 12))
            text: root.label
            elide: Text.ElideRight
            font.weight: Font.DemiBold
        }

        SettingsTool {
            Accessible.name: `${root.label}, reset to default`
            x: words.width + 4
            anchors.verticalCenter: parent.verticalCenter
            size: 30
            visible: opacity > 0
            enabled: root.changed
            opacity: shown.value
            icon: "restart_alt"
            tip: root.changed ? `reset to ${Catalogue.show(root.row, SettingsState.defaultOf(root.key), SettingsState)}` : ""
            onClicked: SettingsState.reset(root.key)

            Follow {
                id: shown

                target: root.changed && hover.hovered ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }

        StyledText {
            id: worth

            Accessible.ignored: true
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.toggles
            text: root.said
            color: Appearance.colour.textDim
        }

        Toggle {
            id: turn

            Accessible.name: root.label
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.toggles
            enabled: !root.off
            checked: root.toggles && !!root.value
            onToggled: root.set(!root.value)
        }
    }

    Item {
        id: inside

        y: root.headed ? head.height + root.gap : 0
        width: parent.width
        height: childrenRect.height
        enabled: !root.off && root.held === null
        opacity: root.off ? Appearance.opacity.disabled : 1
    }
}
