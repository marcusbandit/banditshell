import QtQuick
import qs.config
import qs.components

Item {
    id: root

    Accessible.role: Accessible.Button
    Accessible.name: root.label
    Accessible.description: [root.detail, ...root.columns.map(column => column.text)].filter(part => !!part).join(", ")
    Accessible.focusable: root.keyable
    Accessible.selected: root.selected
    Accessible.onPressAction: root.pressFromTree()

    property string icon: ""

    property string iconSource: ""
    property string glyph: ""
    readonly property bool hasImage: iconSource !== "" && image.status === Image.Ready

    property Component mark: null

    property real iconSize: Appearance.font.iconSize
    property real rowHeight: Math.max(Appearance.sizes.rowHeight, iconSize + Appearance.padding.normal * 2)

    property real labelSize: Appearance.font.size.small

    property bool inlineDetail: false

    property string label: ""
    property string detail: ""
    property int detailShared: 0
    property var columns: []
    property real trailingRoom: 0
    property bool selected: false

    property color hue: "transparent"
    property bool lit: false
    property bool iconLit: root.lit
    readonly property bool wearsHue: Appearance.hued && root.lit && root.hue.a > 0
    readonly property bool iconHued: Appearance.hued && root.iconLit && root.hue.a > 0
    property bool interactive: true

    property string tip: ""
    property bool tips: true

    default property alias trailing: trailingSlot.data

    property bool askable: false

    signal activated
    signal asked(real x, real y)

    readonly property bool keyable: root.interactive

    function press(): void {
        root.activated();
    }

    function pressFromTree(): void {
        if (root.interactive && root.enabled)
            root.press();
    }

    readonly property bool hovered: interactive && pointer.containsMouse

    implicitWidth: parent ? parent.width : 0

    implicitHeight: Math.max(root.rowHeight, stack.implicitHeight + Appearance.padding.small * 2, trailingSlot.childrenRect.height + Appearance.padding.small * 2)

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: plate.value
    }

    FocusMark {
        shown: root.activeFocus
    }

    FollowColour {
        id: plate

        target: root.selected ? Appearance.colour.fillStrong : root.hovered ? Appearance.colour.fill : "transparent"
        speed: Appearance.animation.revealSpeed
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: root.askable ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.asked(mouse.x, mouse.y) : root.activated()
    }

    readonly property bool cut: title.truncated || detail.truncated || detail.trimmed || !!root.detail && !detail.visible && !root.columns.length

    readonly property string hoverText: {
        if (!root.cut)
            return root.tip;
        if (root.tip)
            return `${root.label}, ${root.tip}`;
        return root.detail ? `${root.label} · ${root.detail}` : root.label;
    }

    HoverTip {
        host: root
        asked: root.tips && pointer.containsMouse
        text: pointer.containsMouse ? root.hoverText : ""
    }

    Loader {
        id: custom

        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        active: !!root.mark
        visible: active
        sourceComponent: root.mark
    }

    Icon {
        id: glyph

        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        visible: (!!root.icon || !!root.glyph) && !root.hasImage && !root.mark
        width: root.glyph ? root.iconSize : implicitWidth
        size: root.iconSize
        name: root.icon
        glyph: root.glyph
        color: root.iconHued ? root.hue : root.selected ? Appearance.colour.text : Appearance.colour.textDim
    }

    Image {
        id: image

        anchors.left: parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        width: root.iconSize
        height: width
        sourceSize.width: width * Screen.devicePixelRatio
        sourceSize.height: height * Screen.devicePixelRatio

        visible: root.hasImage && !root.mark
        source: root.iconSource
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        smooth: true
    }

    Item {
        id: stack

        anchors.left: root.mark ? custom.right : root.hasImage ? image.right : root.icon || root.glyph ? glyph.right : parent.left
        anchors.leftMargin: Appearance.padding.normal
        anchors.right: trailingSlot.left
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        implicitHeight: root.inlineDetail ? Math.max(title.implicitHeight, detail.implicitHeight) : title.implicitHeight + (detail.visible ? detail.implicitHeight : 0)
        height: implicitHeight

        StyledText {
            id: title

            Accessible.ignored: true

            anchors.left: parent.left
            anchors.top: parent.top

            width: root.columns.length ? Math.min(parent.width, fields.x - stack.x - Appearance.padding.large) : root.inlineDetail ? parent.width - (detail.visible ? detail.width + Appearance.padding.large : 0) : parent.width

            text: root.label
            font.pixelSize: root.labelSize
            color: root.selected ? Appearance.colour.text : Appearance.colour.textDim
            elide: Text.ElideRight
        }

        StyledText {
            id: detail

            Accessible.ignored: true

            anchors.right: root.inlineDetail ? parent.right : undefined
            anchors.left: root.inlineDetail ? undefined : parent.left
            anchors.top: root.inlineDetail ? undefined : title.bottom
            anchors.verticalCenter: root.inlineDetail ? parent.verticalCenter : undefined

            readonly property real spare: parent.width - title.implicitWidth - Appearance.padding.large
            readonly property real room: root.inlineDetail ? (detail.spare >= Appearance.font.size.small * 5 ? detail.spare : 0) : parent.width
            readonly property bool trimmed: root.detailShared > 0 && !root.columns.length && whole.advanceWidth > detail.room

            width: root.inlineDetail ? Math.min(implicitWidth, detail.room) : parent.width
            horizontalAlignment: root.inlineDetail ? Text.AlignRight : Text.AlignLeft

            visible: !!root.detail && !root.columns.length && detail.room > 0
            text: detail.trimmed ? `…${root.detail.slice(root.detailShared)}` : root.detail
            font.pixelSize: Appearance.font.size.small
            color: root.wearsHue ? root.hue : Appearance.colour.textFaint
            elide: Text.ElideRight
        }
    }

    TextMetrics {
        id: whole

        text: root.detailShared > 0 ? root.detail : ""
        font: detail.font
    }

    FontMetrics {
        id: digits

        font.family: Appearance.font.family
        font.pixelSize: Appearance.font.size.small
    }

    Row {
        id: fields

        anchors.right: parent.right
        anchors.rightMargin: Appearance.padding.normal + root.trailingRoom
        anchors.verticalCenter: parent.verticalCenter
        spacing: Appearance.padding.large
        visible: root.columns.length > 0

        Repeater {
            model: root.columns

            delegate: StyledText {
                id: field

                required property var modelData

                Accessible.ignored: true

                width: Math.ceil(digits.advanceWidth("0") * (field.modelData.chars ?? field.modelData.text.length))
                opacity: fields.x + field.x + field.width <= trailingSlot.x - Appearance.padding.normal ? 1 : 0
                text: field.modelData.text
                font.pixelSize: Appearance.font.size.small
                color: field.modelData.tone === "lit" ? Appearance.colour.accent : field.modelData.tone === "dim" ? Appearance.colour.textGhost : Appearance.colour.textFaint
                elide: Text.ElideRight
            }
        }
    }

    Item {
        id: trailingSlot

        anchors.right: parent.right
        anchors.rightMargin: Appearance.padding.normal
        anchors.verticalCenter: parent.verticalCenter

        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
        width: implicitWidth
        height: implicitHeight
    }

}
