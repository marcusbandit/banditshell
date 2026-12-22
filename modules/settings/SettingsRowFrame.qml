import QtQuick
import qs.config
import qs.components
import "catalogue.js" as Catalogue

Item {
    id: root

    Accessible.role: root.interactive ? Accessible.Button : Accessible.Grouping
    Accessible.name: root.label
    Accessible.description: [root.detail, root.pending].filter(part => part !== "").join(", ")
    Accessible.selected: root.selected
    Accessible.onPressAction: {
        if (root.interactive && !root.off)
            root.activated();
    }

    property string icon: ""
    property real iconFill: 0
    property color iconColour: root.selected ? Appearance.colour.text : Appearance.colour.textDim
    property string label: ""
    property string detail: ""
    property color detailColour: Appearance.colour.textFaint
    property int detailLines: 1
    property bool card: false
    property bool joinedAbove: false
    property bool joinedBelow: false
    property bool looseAbove: false
    property bool looseBelow: false
    property string pending: ""
    property bool selected: false
    property bool off: false
    property bool interactive: true
    property bool notice: false
    property bool flashing: false
    property real flashStamp: 0
    property real minHeight: root.card ? 64 : Appearance.sizes.rowHeight
    property Component lead: null
    property Component under: null
    property Component below: null
    property string prefix: ""
    property bool changed: false
    property string resetTip: ""

    default property alias trailing: trail.data

    signal activated
    signal asked(real x, real y)
    signal pointed
    signal resetAsked
    signal opened

    readonly property bool hovered: hover.hovered
    readonly property bool hot: root.hovered && root.interactive && !root.off
    readonly property bool pressed: press.pressed && root.interactive && !root.off
    readonly property bool loose: root.card && (root.hot || root.pressed)

    readonly property real gapX: Appearance.padding.normal
    readonly property real gapY: Appearance.padding.small
    readonly property real padX: root.card ? 20 : Appearance.padding.normal
    readonly property real padY: root.card ? 14 : Appearance.padding.small

    readonly property real leadWidth: leadSlot.visible ? leadSlot.width + root.gapX : 0
    readonly property real inner: root.width - root.padX * 2
    readonly property real trailWidth: trail.implicitWidth
    readonly property real labelMin: 150
    readonly property real need: Math.ceil(Math.max(labelInk.advanceWidth, Math.min(root.labelMin, detailInk.advanceWidth)))
    readonly property bool wrapped: root.trailWidth > 0 && root.leadWidth + root.need + root.gapX + root.trailWidth > root.inner

    readonly property bool textWraps: labelText.lineCount > 1 || detailText.visible && detailText.lineCount > 1
    readonly property real firstLine: labelText.lineCount > 0 ? labelText.implicitHeight / labelText.lineCount : 0

    readonly property real lineHeight: Math.max(words.implicitHeight, leadSlot.visible ? leadSlot.height : 0, root.wrapped ? 0 : trail.implicitHeight)

    readonly property real topRoom: belowSlot.active ? Math.max(root.padY, 16) : root.padY
    readonly property real wrapRoom: root.wrapped ? root.gapY + trail.implicitHeight : 0
    readonly property real belowRoom: belowSlot.active ? belowSlot.height + 14 : 0

    implicitHeight: Math.max(root.minHeight, root.topRoom * 2 + root.lineHeight + root.wrapRoom + root.belowRoom)
    readonly property real lineTop: belowSlot.active || root.wrapped ? root.topRoom : (root.height - root.lineHeight) / 2

    TextMetrics {
        id: labelInk

        font: labelText.font
        text: root.trailWidth > 0 ? root.label : ""
    }

    TextMetrics {
        id: detailInk

        font: detailText.font
        text: root.trailWidth > 0 ? root.detail : ""
    }

    Item {
        id: skin

        anchors.fill: parent
        anchors.leftMargin: squeeze.value
        anchors.rightMargin: squeeze.value

        Spring {
            id: squeeze

            target: root.pressed ? Appearance.padding.hair : 0
            stiffness: 420
            damping: 26
            epsilon: 0.01
        }

        SettingsTile {
            id: tile

            anchors.fill: parent
            visible: root.card
            color: Appearance.colour.tile
            joinedTop: root.joinedAbove
            joinedBottom: root.joinedBelow
            looseAbove: root.looseAbove
            looseBelow: root.looseBelow
            loose: root.loose
        }

        SquircleRect {
            id: plate

            anchors.fill: parent
            radius: Appearance.rounding.normal
            topLeftRadius: root.card ? tile.topLeft : radius
            topRightRadius: root.card ? tile.topRight : radius
            bottomLeftRadius: root.card ? tile.bottomLeft : radius
            bottomRightRadius: root.card ? tile.bottomRight : radius
            color: root.notice || root.pressed ? Appearance.colour.fillStronger : Appearance.colour.fillStrong
            opacity: plateShown.value

            Follow {
                id: plateShown

                target: root.notice || root.hot || root.selected ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }

        SquircleRect {
            id: flash

            anchors.fill: parent
            radius: Appearance.rounding.normal
            topLeftRadius: root.card ? tile.topLeft : radius
            topRightRadius: root.card ? tile.topRight : radius
            bottomLeftRadius: root.card ? tile.bottomLeft : radius
            bottomRightRadius: root.card ? tile.bottomRight : radius
            color: Qt.alpha(Appearance.colour.chosen, 0.22)
            opacity: flashLevel.value

            Follow {
                id: flashLevel

                target: 0
                speed: Appearance.animation.settleSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }

            Timer {
                id: flashHold

                interval: 560
                onTriggered: flashLevel.target = 0
            }
        }
    }

    function pulse(): void {
        flashLevel.target = 1;
        flashLevel.snap();
        flashHold.restart();
    }

    onFlashingChanged: if (root.flashing)
        root.pulse()

    onFlashStampChanged: if (root.flashStamp > 0)
        root.pulse()

    HoverHandler {
        id: hover

        onHoveredChanged: if (hovered)
            root.pointed()
    }

    MouseArea {
        id: press

        anchors.fill: parent
        enabled: !root.off && root.interactive
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: !root.off
        onTapped: point => root.asked(point.position.x, point.position.y)
    }

    Item {
        id: leadSlot

        x: root.padX
        y: root.textWraps ? words.y + (root.firstLine - height) / 2 : root.lineTop + (root.lineHeight - height) / 2
        width: leadLoader.active ? leadLoader.width : Appearance.font.iconSize
        height: leadLoader.active ? leadLoader.height : Appearance.font.iconSize
        visible: leadLoader.active || root.icon !== ""
        opacity: root.off ? Appearance.opacity.disabled : 1

        Icon {
            anchors.centerIn: parent
            visible: !leadLoader.active
            name: root.icon
            fill: root.iconFill
            color: root.notice ? Appearance.colour.text : root.iconColour
        }

        Loader {
            id: leadLoader

            active: !!root.lead
            sourceComponent: root.lead
        }
    }

    Column {
        id: words

        x: root.padX + root.leadWidth
        y: root.lineTop + (root.lineHeight - implicitHeight) / 2
        width: root.wrapped ? root.inner - root.leadWidth : Math.max(0, root.inner - root.leadWidth - (root.trailWidth > 0 ? root.trailWidth + root.gapX : 0))
        opacity: root.off ? Appearance.opacity.disabled : 1

        StyledText {
            id: labelText

            Accessible.ignored: true

            width: parent.width
            text: root.prefix ? `${root.prefix}  <font color="${Appearance.colour.textDim}">${root.label}</font>` : root.label
            textFormat: root.prefix ? Text.StyledText : Text.PlainText
            font.weight: root.card ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
            wrapMode: root.wrapped ? Text.Wrap : Text.NoWrap
            color: root.notice || root.card || root.hot || root.selected ? Appearance.colour.text : Appearance.colour.textDim
            visible: root.label !== ""

            MouseArea {
                width: Math.min(labelText.contentWidth, labelText.width)
                height: labelText.height
                visible: root.prefix !== ""
                cursorShape: Qt.PointingHandCursor
                onClicked: root.opened()
            }
        }

        StyledText {
            id: detailText

            Accessible.ignored: true

            width: parent.width
            text: Catalogue.sentence(root.detail)
            elide: Text.ElideRight
            wrapMode: root.detailLines > 1 ? Text.Wrap : Text.NoWrap
            maximumLineCount: root.detailLines
            color: root.notice ? Appearance.colour.textDim : root.detailColour
            visible: root.detail !== ""
        }

        Row {
            visible: root.pending !== ""
            spacing: Appearance.padding.small

            SquircleRect {
                y: (Appearance.font.line.small - height) / 2
                width: 6
                height: 6
                pill: "object"
                color: Appearance.colour.chosen
            }

            StyledText {
                Accessible.ignored: true
                width: words.width - 6 - Appearance.padding.small
                text: Catalogue.sentence(root.pending)
                wrapMode: Text.Wrap
                color: Appearance.colour.text
            }
        }

        Loader {
            width: parent.width
            active: !!root.under
            visible: active
            sourceComponent: root.under
        }
    }

    SettingsTool {
        x: words.x + labelText.contentWidth + 4
        y: words.y + (root.firstLine - height) / 2
        Accessible.name: `${root.label}, reset to default`
        size: 30
        visible: root.changed || opacity > 0
        enabled: root.changed
        opacity: undoShown.value
        icon: "restart_alt"
        tip: root.resetTip
        onClicked: root.resetAsked()

        Follow {
            id: undoShown

            target: root.changed && root.hovered && !root.off ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }
    }

    Loader {
        id: belowSlot

        x: root.padX
        y: root.lineTop + root.lineHeight + root.wrapRoom + 14
        width: root.inner
        active: !!root.below
        visible: active
        opacity: root.off ? Appearance.opacity.disabled : 1
        enabled: !root.off
        sourceComponent: root.below
    }

    Row {
        id: trail

        x: root.width - root.padX - width
        y: root.wrapped ? root.lineTop + root.lineHeight + root.gapY : root.textWraps ? words.y + Math.max(0, (root.firstLine - height) / 2) : root.lineTop + (root.lineHeight - height) / 2
        spacing: Appearance.padding.normal
        opacity: root.off ? Appearance.opacity.disabled : 1
        enabled: !root.off
    }
}
