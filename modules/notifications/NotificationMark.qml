pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Notifications
import qs.config
import qs.components
import qs.services

Item {
    id: root

    required property var entry

    property real size: Appearance.sizes.notificationBadge
    property real radius: Appearance.rounding.normal
    property real power: Appearance.rounding.power
    property real decodeSize: root.size

    readonly property bool badged: root.size >= Appearance.sizes.notificationBadge
    property real badging: -1
    readonly property real badgeLevel: root.badging >= 0 ? Math.max(0, Math.min(1, root.badging)) : root.badged ? 1 : 0

    readonly property bool urgent: root.entry?.urgency === NotificationUrgency.Critical

    readonly property string picture: root.entry?.picture ?? ""
    readonly property string spec: root.entry?.markSpec ?? ""

    readonly property bool pictured: root.picture !== "" && art.ready

    readonly property real badgeSize: root.badging >= 0 ? root.size * 0.4 : Math.round(root.size * 0.4)
    readonly property real ring: Math.max(2, Math.round(root.size / 16))
    readonly property real gap: Math.max(1, root.size / 28)

    implicitWidth: root.size
    implicitHeight: root.size

    AppMark {
        anchors.centerIn: parent
        visible: !root.pictured
        spec: root.spec
        size: root.size
        fallback: root.urgent ? "priority_high" : "notifications"
        color: root.spec !== "" ? Appearance.colour.text : root.urgent ? Appearance.colour.alarm : Appearance.colour.textDim
        fits: AppIcons.fits
        onMeasured: (path, box) => AppIcons.recordFit(path, box)
    }

    SquircleImage {
        id: art

        anchors.fill: parent
        source: root.picture
        fillMode: Image.PreserveAspectCrop
        radius: root.radius
        power: root.power
        decodeWidth: root.decodeSize
        decodeHeight: root.decodeSize
        notchX: corner.x + corner.width / 2
        notchY: corner.y + corner.height / 2
        notchRadius: corner.visible ? (root.badgeSize / 2 + root.gap) * root.badgeLevel : 0
    }

    SquircleRect {
        anchors.fill: parent
        radius: root.radius
        cornerPower: root.power
        stroke: Appearance.colour.alarm
        strokeWidth: root.ring
        visible: root.urgent && root.badged
    }

    Item {
        id: corner

        readonly property real across: root.badgeSize + root.ring * 2

        x: root.width - corner.across + root.ring
        y: root.height - corner.across + root.ring
        width: corner.across
        height: corner.across
        visible: root.pictured && root.badgeLevel > 0.001 && root.spec !== ""
        opacity: root.badgeLevel
        scale: 0.5 + 0.5 * root.badgeLevel

        Loader {
            anchors.centerIn: parent
            active: corner.visible

            sourceComponent: AppMark {
                spec: root.spec
                size: root.badgeSize
                color: Appearance.colour.text
                fits: AppIcons.fits
                onMeasured: (path, box) => AppIcons.recordFit(path, box)
            }
        }
    }
}
