import QtQuick
import qs.config
import qs.components
import qs.modules.settings
import "../../../catalogue.js" as Catalogue
import "shelf.js" as Shelf

Item {
    id: root

    property var row: ({})
    property bool tunable: false
    property bool tuned: false
    property bool aimed: false
    property bool movable: false

    signal tuneAsked
    signal carried(real x, real y)
    signal dropped

    readonly property string key: root.row.k ?? ""
    readonly property string label: Catalogue.labelOf(root.row)
    readonly property bool off: !!root.row.dis && !!root.row.dis(SettingsState)
    readonly property bool on: !!SettingsState.v(root.key) && (root.key !== "widgetWeather" || !!SettingsState.v("weatherShow"))
    readonly property bool keyable: !root.off
    readonly property bool flashing: !!SettingsView.flash && SettingsView.flash.uid === root.row.uid
    readonly property bool lifted: pointer.lifted

    function press(): void {
        if (root.off)
            return;
        const next = !root.on;
        if (next && root.key === "widgetWeather" && !SettingsState.v("weatherShow"))
            SettingsState.set("weatherShow", true);
        if (next !== !!SettingsState.v(root.key))
            SettingsState.set(root.key, next);
    }

    Accessible.role: Accessible.CheckBox
    Accessible.name: root.label
    Accessible.checkable: true
    Accessible.checked: root.on
    Accessible.focusable: root.keyable
    Accessible.onPressAction: root.press()
    Accessible.onToggleAction: root.press()

    opacity: root.off ? Appearance.opacity.disabled : 1

    FocusMark {
        shown: root.activeFocus || root.flashing || root.aimed
    }

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: pointer.containsMouse && !root.off ? Appearance.colour.fillStrong : Appearance.colour.fill
        rim: 0.7
    }

    WidgetFace {
        x: 16
        y: 50
        width: root.width - 32
        height: foot.y - y - 10
        widget: Shelf.DESK[root.key] ?? ""
        opacity: glow.value

        Follow {
            id: glow

            target: root.on ? 1 : 0.35
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    MouseArea {
        id: pointer

        property point from: Qt.point(0, 0)
        property bool lifted: false

        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.off
        preventStealing: root.movable
        cursorShape: pointer.lifted ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        onPressed: mouse => pointer.from = pointer.mapToItem(root.parent, mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (!pointer.pressed || !root.movable)
                return;
            const at = pointer.mapToItem(root.parent, mouse.x, mouse.y);
            if (!pointer.lifted && Math.hypot(at.x - pointer.from.x, at.y - pointer.from.y) < 8)
                return;
            pointer.lifted = true;
            root.carried(at.x - pointer.from.x, at.y - pointer.from.y);
        }
        onReleased: {
            if (!pointer.lifted)
                return pointer.containsMouse ? root.press() : undefined;
            pointer.lifted = false;
            root.dropped();
        }
        onCanceled: {
            pointer.lifted = false;
            root.dropped();
        }
    }

    StyledText {
        id: foot

        Accessible.ignored: true
        x: 14
        y: root.height - height - 12
        width: root.width - 24
        text: root.label
        elide: Text.ElideRight
        font.weight: Font.DemiBold
        color: root.on ? Appearance.colour.text : Appearance.colour.textDim
    }

    SettingsTool {
        Accessible.name: `${root.label} settings`
        x: 8
        y: 8
        visible: root.tunable
        size: 34
        icon: "tune"
        tint: Appearance.colour.textDim
        on: root.tuned
        onClicked: root.tuneAsked()
    }

    Toggle {
        id: toggle

        Accessible.name: root.label
        x: root.width - width - 14
        y: 8 + (34 - height) / 2
        keyable: false
        ink: SettingsLook.inkOn(SettingsLook.hue)
        checked: root.on
        enabled: !root.off
        onToggled: root.press()
    }
}
