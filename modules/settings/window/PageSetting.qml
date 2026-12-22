import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../catalogue.js" as Catalogue

Item {
    id: root

    Accessible.role: Accessible.Grouping
    Accessible.name: root.label

    property var row: ({})
    property string label: Catalogue.labelOf(root.row)
    property string reading: ""
    property bool headed: true
    property real around: Appearance.padding.small
    default property alias content: inside.data
    property alias trailing: tail.data

    readonly property string key: root.row.k ?? ""
    readonly property var value: root.key ? SettingsState.v(root.key) : undefined
    readonly property bool off: !!root.row.dis && !!root.row.dis(SettingsState)
    readonly property bool changed: !!root.key && !root.off && SettingsState.resettable(root.key) && Catalogue.changed(root.value, SettingsState.defaultOf(root.key))
    readonly property bool flashing: !!SettingsView.flash && !!root.row.uid && SettingsView.flash.uid === root.row.uid
    readonly property real flashStamp: root.flashing ? SettingsView.flash.at : 0

    function set(next: var): void {
        if (!root.off)
            SettingsState.set(root.key, next);
    }

    function reset(): void {
        flash.pulse();
        SettingsState.reset(root.key);
    }

    function ask(x: real, y: real): void {
        if (root.changed)
            SettingsView.askMenuAt(root, x, y, [
                {
                    icon: "restart_alt",
                    label: "Reset to default",
                    run: () => root.reset()
                }
            ], -1);
    }

    width: parent ? parent.width : 0
    implicitHeight: (root.headed ? head.height + Appearance.padding.small : 0) + inside.childrenRect.height
    height: implicitHeight

    onFlashStampChanged: if (root.flashStamp > 0)
        flash.pulse()
    Component.onCompleted: if (root.flashStamp > 0 && Date.now() - root.flashStamp < 1500)
        flash.pulse()

    SquircleRect {
        id: flash

        function pulse(): void {
            level.target = 1;
            level.snap();
            hold.restart();
        }

        anchors.fill: parent
        anchors.margins: -root.around
        radius: Appearance.rounding.normal
        color: Qt.alpha(Appearance.colour.chosen, 0.22)
        opacity: level.value
        visible: opacity > 0

        Follow {
            id: level

            speed: Appearance.animation.settleSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }

        Timer {
            id: hold

            interval: 560
            onTriggered: level.target = 0
        }
    }

    HoverHandler {
        id: hover
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: point => root.ask(point.position.x, point.position.y)
    }

    Item {
        id: head

        width: root.width
        height: 36
        visible: root.headed

        StyledText {
            id: words

            Accessible.role: Accessible.StaticText
            Accessible.name: [root.label, root.reading].filter(Boolean).join(", ")
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, tail.x - (root.changed ? undo.width : 0) - Appearance.padding.small)
            text: root.label
            elide: Text.ElideRight
            font.weight: Font.DemiBold
            opacity: root.off ? Appearance.opacity.disabled : 1
        }

        SettingsTool {
            id: undo

            Accessible.name: `${root.label}, reset to default`
            x: words.width + 4
            anchors.verticalCenter: parent.verticalCenter
            size: 30
            icon: "restart_alt"
            tip: root.changed ? `reset to ${String(Catalogue.show(root.row, SettingsState.defaultOf(root.key), SettingsState)) || "empty"}` : ""
            enabled: root.changed
            visible: opacity > 0
            opacity: undoShown.value
            onClicked: root.reset()

            Follow {
                id: undoShown

                target: root.changed && hover.hovered ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }

        Row {
            id: tail

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.normal

            StyledText {
                Accessible.ignored: true
                anchors.verticalCenter: parent.verticalCenter
                visible: root.reading !== ""
                text: root.reading
                color: Appearance.colour.textDim
                opacity: root.off ? Appearance.opacity.disabled : 1
            }
        }
    }

    Item {
        id: inside

        y: root.headed ? head.height + Appearance.padding.small : 0
        width: root.width
        height: childrenRect.height
        opacity: root.off ? Appearance.opacity.disabled : 1
        enabled: !root.off
    }
}
