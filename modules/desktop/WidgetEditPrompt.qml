pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.components.marks
import qs.services
import "paste-chord.js" as PasteChord

Item {
    id: root

    property Item widget: null
    property string mode: "widget"
    property bool createOpen: false
    property var createContext: null
    property var preGrab: null
    property GlassSource backdrop: null
    property rect area: Qt.rect(0, 0, 0, 0)
    property point anchor: Qt.point(0, 0)

    readonly property bool isCreate: root.mode === "create"
    readonly property bool open: root.isCreate ? root.createOpen : root.widget !== null
    readonly property bool isOptions: root.mode === "options"
    readonly property var meta: WidgetEditor.metaFor(root.widget)
    readonly property var targets: WidgetEditor.targets
    readonly property int selectedIndex: Math.max(0, root.targets.findIndex(t => t.id === root.selectedTarget))
    readonly property var activeTarget: root.targets[root.selectedIndex] ?? null
    readonly property bool hasText: input.text.trim() !== ""
    readonly property bool dictating: Dictation.live
    readonly property bool listening: Dictation.phase === "listening"
    readonly property bool processing: Dictation.phase === "processing"
    readonly property bool shotShown: !root.isCreate && root.attachShot && root.shotPreview.toString() !== ""
    readonly property bool stateShown: !root.isCreate && root.attachState && root.stateSnapshot !== null
    readonly property bool hasAttachments: root.shotShown || root.stateShown
    readonly property string stateChipText: root.stateSnapshot ? (root.isOptions ? WidgetEditor.optionsSummary(root.stateSnapshot) : WidgetEditor.stateSummary(root.stateSnapshot)) : ""
    readonly property string stateTipText: root.stateSnapshot ? (root.isOptions ? WidgetEditor.optionsTooltip(root.stateSnapshot) : WidgetEditor.stateTooltip(root.stateSnapshot)) : ""
    readonly property real pad: Appearance.padding.normal
    readonly property real edge: Appearance.padding.normal
    readonly property real chipHeight: Math.max(Appearance.sizes.minTarget, Math.round(Appearance.font.line.small + Appearance.padding.small * 2))
    readonly property real panelWidth: Math.min(Math.round(Appearance.font.size.small * 34), Math.max(280, root.area.width - root.edge * 2))
    readonly property real leftEdge: root.area.x + root.edge
    readonly property real topEdge: root.area.y + root.edge
    readonly property real rightEdge: root.area.x + root.area.width - root.edge
    readonly property real bottomEdge: root.area.y + root.area.height - root.edge
    readonly property real panelX: Math.max(root.leftEdge, Math.min(root.anchor.x + panel.width > root.rightEdge ? root.anchor.x - panel.width : root.anchor.x, root.rightEdge - panel.width))
    readonly property real panelY: Math.max(root.topEdge, Math.min(root.anchor.y + panel.height > root.bottomEdge ? root.anchor.y - panel.height : root.anchor.y, root.bottomEdge - panel.height))
    readonly property string stateTag: {
        if (!root.widget)
            return "";
        const parts = [];
        if (root.widget.form)
            parts.push(root.widget.form);
        if (root.widget.situation)
            parts.push(root.widget.situation);
        return parts.join(" · ");
    }

    property string selectedTarget: ""
    property bool dictatingHere: false
    property bool heardSpeech: false
    property int captureGen: 0
    property url shotPreview: ""
    property string shotPath: ""
    property bool attachShot: true
    property var stateSnapshot: null
    property bool attachState: true

    readonly property string storedDraft: root.open ? WidgetEditor.draftFor(root.meta.key, root.mode) : ""

    signal closed

    function loadDraft(): void {
        if (!root.open || input.text === root.storedDraft || (!root.hasText && root.storedDraft === ""))
            return;
        input.text = root.storedDraft;
        input.cursorPosition = input.length;
    }

    onStoredDraftChanged: root.loadDraft()

    function capture(): void {
        root.captureGen += 1;
        root.shotPreview = "";
        root.shotPath = "";
        root.stateSnapshot = null;
        if (root.isCreate) {
            root.attachShot = false;
            root.attachState = false;
            return;
        }
        const target = root.widget;
        if (!target)
            return;
        const gen = root.captureGen;
        const key = root.meta.key;
        root.attachShot = true;
        root.stateSnapshot = WidgetEditor.snapshot(target);
        root.attachState = true;
        if (root.isOptions && !root.preGrab) {
            root.attachShot = false;
            return;
        }
        if (root.isOptions) {
            root.shotPreview = root.preGrab.url;
            root.shotPath = WidgetEditor.saveGrab(root.preGrab, `${key}-settings`);
            return;
        }
        target.grabToImage(result => {
            if (gen !== root.captureGen || !root.open)
                return;
            root.shotPreview = result.url;
            root.shotPath = WidgetEditor.saveGrab(result, key);
        });
    }

    function dismiss(): void {
        if (!root.open)
            return;
        root.captureGen += 1;
        silenceTimer.stop();
        if (root.dictatingHere && Dictation.live)
            Dictation.cancel();
        root.dictatingHere = false;
        root.heardSpeech = false;
        root.shotPreview = "";
        root.shotPath = "";
        root.stateSnapshot = null;
        root.closed();
    }

    function send(): void {
        if (!root.hasText || root.dictating || !root.activeTarget)
            return;
        if (root.isCreate) {
            if (WidgetEditor.submitCreate(root.activeTarget.id, input.text, root.createContext))
                root.dismiss();
            return;
        }
        if (!root.widget)
            return;
        const attachments = {
            mode: root.mode,
            screenshotPath: root.attachShot ? root.shotPath : "",
            includeState: root.attachState,
            snapshot: root.stateSnapshot
        };
        if (WidgetEditor.submit(root.widget, root.activeTarget.id, input.text, attachments))
            root.dismiss();
    }

    function toggleVoice(): void {
        input.forceActiveFocus();
        if (root.listening) {
            silenceTimer.stop();
            Dictation.toggleStream();
            return;
        }
        if (root.dictating)
            return;
        root.dictatingHere = true;
        root.heardSpeech = false;
        silenceTimer.stop();
        Dictation.toggleStream();
    }

    function actionPress(): void {
        if (root.dictating)
            root.toggleVoice();
        else if (root.hasText)
            root.send();
        else
            root.toggleVoice();
    }

    function dropShot(): void {
        root.attachShot = false;
        input.forceActiveFocus();
    }

    function dropState(): void {
        root.attachState = false;
        input.forceActiveFocus();
    }

    function pickTarget(id: string): void {
        root.selectedTarget = id;
        WidgetEditor.lastTarget = root.selectedTarget;
        input.forceActiveFocus();
    }

    function cycleTarget(): void {
        if (root.targets.length < 2)
            return;
        root.selectedTarget = root.targets[(root.selectedIndex + 1) % root.targets.length].id;
        WidgetEditor.lastTarget = root.selectedTarget;
    }

    visible: root.open

    onOpenChanged: {
        if (!root.open)
            return;
        root.selectedTarget = WidgetEditor.preferredTarget();
        root.dictatingHere = false;
        root.heardSpeech = false;
        silenceTimer.stop();
        input.text = WidgetEditor.draftFor(root.meta.key, root.mode);
        input.cursorPosition = input.length;
        root.capture();
        Qt.callLater(() => input.forceActiveFocus());
    }

    Window.onActiveChanged: if (root.open && root.Window.active)
        input.forceActiveFocus()

    Connections {
        target: Dictation

        function onPhaseChanged(): void {
            if (!root.open)
                return;
            if (Dictation.phase === "listening") {
                input.forceActiveFocus();
            } else if (Dictation.phase === "idle") {
                silenceTimer.stop();
                root.dictatingHere = false;
                root.heardSpeech = false;
                input.forceActiveFocus();
            }
        }

        function onLevelsChanged(): void {
            if (!root.open || !root.dictatingHere || Dictation.phase !== "listening")
                return;
            const list = Dictation.levels;
            const level = list.length > 0 ? list[list.length - 1] : 0;
            if (level >= 0.1) {
                root.heardSpeech = true;
                silenceTimer.restart();
            }
        }
    }

    Timer {
        id: silenceTimer

        interval: 2200
        onTriggered: {
            if (root.open && root.dictatingHere && root.heardSpeech && Dictation.phase === "listening")
                Dictation.toggleStream();
        }
    }

    MouseArea {
        Accessible.ignored: true

        anchors.fill: parent
        enabled: root.open
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: root.dismiss()
    }

    GlassPanel {
        id: panel

        Accessible.role: Accessible.Dialog
        Accessible.name: heading.text

        x: root.panelX
        y: root.panelY
        width: root.panelWidth
        height: body.implicitHeight + root.pad * 2
        radius: Appearance.rounding.normal
        solid: Appearance.opacity.menu
        backdrop: root.backdrop

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
        }

        Column {
            id: body

            x: root.pad
            y: root.pad
            width: panel.width - root.pad * 2
            spacing: Appearance.padding.normal

            Item {
                width: parent.width
                height: Math.max(titleRow.implicitHeight, closeButton.height)

                Row {
                    id: titleRow

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - closeButton.width - Appearance.padding.small
                    spacing: Appearance.padding.small

                    StyledText {
                        id: heading

                        Accessible.ignored: true
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.isCreate ? "Create widget" : root.isOptions ? `Edit ${root.meta.label} settings` : `Edit ${root.meta.label}`
                        color: Appearance.colour.text
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    StyledText {
                        visible: !root.isCreate && !root.isOptions && root.stateTag !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.stateTag
                        color: Appearance.colour.textFaint
                        font.pixelSize: Appearance.font.size.small
                    }
                }

                Item {
                    id: closeButton

                    Accessible.role: Accessible.Button
                    Accessible.name: "Close"
                    Accessible.onPressAction: root.dismiss()

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(Appearance.font.iconSize * 1.5)
                    height: closeButton.width

                    SquircleRect {
                        anchors.fill: parent
                        pill: "object"
                        color: Appearance.colour.fill
                        opacity: closeHover.hovered ? 1 : 0
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "close"
                        size: Appearance.icon.small
                        color: closeHover.hovered ? Appearance.colour.text : Appearance.colour.textFaint
                    }

                    HoverHandler {
                        id: closeHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismiss()
                    }
                }
            }

            Row {
                id: attachmentRow

                visible: root.hasAttachments
                width: parent.width
                spacing: Appearance.padding.small

                Item {
                    id: shotChip

                    readonly property real thumbH: root.chipHeight - Appearance.padding.small
                    readonly property real thumbRatio: thumbImg.implicitHeight > 0 ? thumbImg.implicitWidth / thumbImg.implicitHeight : 1.5
                    readonly property real thumbW: Math.max(shotChip.thumbH, Math.min(Math.round(shotChip.thumbH * 2.4), Math.round(shotChip.thumbH * shotChip.thumbRatio)))

                    visible: root.shotShown
                    width: Math.min(parent.width, shotRow.implicitWidth + Appearance.padding.small * 2)
                    height: root.chipHeight

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small
                        color: Appearance.colour.fill
                        stroke: Appearance.colour.separator
                        strokeWidth: Appearance.stroke.line
                    }

                    Row {
                        id: shotRow

                        x: Appearance.padding.small
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Appearance.padding.small

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: shotChip.thumbW
                            height: shotChip.thumbH
                            clip: true

                            SquircleRect {
                                anchors.fill: parent
                                radius: Math.round(Appearance.rounding.small * 0.5)
                                color: Appearance.colour.fillStrong
                            }

                            Image {
                                id: thumbImg

                                anchors.fill: parent
                                source: root.shotPreview
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.isOptions ? "Settings" : "Screenshot"
                            color: Appearance.colour.textDim
                            font.pixelSize: Appearance.font.size.small
                        }

                        Item {
                            Accessible.role: Accessible.Button
                            Accessible.name: root.isOptions ? "Remove settings" : "Remove screenshot"
                            Accessible.onPressAction: root.dropShot()

                            anchors.verticalCenter: parent.verticalCenter
                            width: Appearance.icon.small
                            height: Appearance.icon.small

                            Icon {
                                anchors.centerIn: parent
                                name: "close"
                                size: Math.round(Appearance.icon.small * 0.85)
                                color: dropShotHover.hovered ? Appearance.colour.text : Appearance.colour.textFaint
                            }

                            HoverHandler {
                                id: dropShotHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.dropShot()
                            }
                        }
                    }

                    HoverHandler {
                        id: shotHover
                    }

                    FloatingTooltip {
                        text: root.shotPath ? (root.isOptions ? "Widget settings screenshot attached" : "Widget screenshot attached") : "Capturing screenshot..."
                        shown: shotHover.hovered && !dropShotHover.hovered
                    }
                }

                Item {
                    id: stateChip

                    readonly property real avail: Math.max(0, attachmentRow.width - (shotChip.visible ? shotChip.width + attachmentRow.spacing : 0))
                    readonly property real labelCap: Math.max(0, stateChip.avail - Appearance.padding.small * 4 - Appearance.icon.small * 2)

                    visible: root.stateShown
                    width: Math.min(stateChip.avail, stateRow.implicitWidth + Appearance.padding.small * 2)
                    height: root.chipHeight

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small
                        color: Appearance.colour.fill
                        stroke: Appearance.colour.separator
                        strokeWidth: Appearance.stroke.line
                    }

                    Row {
                        id: stateRow

                        x: Appearance.padding.small
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Appearance.padding.small

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: root.isOptions ? "tune" : "data_object"
                            size: Appearance.icon.small
                            color: Appearance.colour.textDim
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, stateChip.labelCap)
                            text: root.isOptions ? (root.stateChipText ? `Options · ${root.stateChipText}` : "Options") : (root.stateChipText ? `State · ${root.stateChipText}` : "State")
                            color: Appearance.colour.textDim
                            font.pixelSize: Appearance.font.size.small
                            elide: Text.ElideRight
                        }

                        Item {
                            Accessible.role: Accessible.Button
                            Accessible.name: root.isOptions ? "Remove options" : "Remove state"
                            Accessible.onPressAction: root.dropState()

                            anchors.verticalCenter: parent.verticalCenter
                            width: Appearance.icon.small
                            height: Appearance.icon.small

                            Icon {
                                anchors.centerIn: parent
                                name: "close"
                                size: Math.round(Appearance.icon.small * 0.85)
                                color: dropStateHover.hovered ? Appearance.colour.text : Appearance.colour.textFaint
                            }

                            HoverHandler {
                                id: dropStateHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.dropState()
                            }
                        }
                    }

                    HoverHandler {
                        id: stateHover
                    }

                    FloatingTooltip {
                        text: root.stateTipText || "Current widget state"
                        shown: stateHover.hovered && !dropStateHover.hovered
                    }
                }
            }

            Item {
                id: fieldBox

                readonly property real inset: Appearance.padding.normal
                readonly property real btnInset: Appearance.padding.small
                readonly property real minH: actionButton.height + fieldBox.btnInset * 2
                readonly property real padY: Math.max(Appearance.padding.small, Math.round((fieldBox.minH - Appearance.font.line.small) / 2))
                readonly property real maxH: Math.round(Appearance.font.line.small * 6) + fieldBox.padY * 2

                width: parent.width
                height: Math.max(fieldBox.minH, Math.min(fieldBox.maxH, input.contentHeight + fieldBox.padY * 2))

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal
                    color: input.activeFocus ? Appearance.colour.fillStrong : Appearance.colour.fill
                    stroke: root.listening ? Appearance.colour.chosen : input.activeFocus ? Appearance.colour.separator : "transparent"
                    strokeWidth: Appearance.stroke.line
                }

                MouseArea {
                    Accessible.ignored: true

                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    onPressed: mouse => {
                        input.forceActiveFocus();
                        mouse.accepted = false;
                    }
                }

                Flickable {
                    id: scroller

                    anchors.left: parent.left
                    anchors.leftMargin: fieldBox.inset
                    anchors.right: actionButton.left
                    anchors.rightMargin: Appearance.padding.small
                    anchors.top: parent.top
                    anchors.topMargin: fieldBox.padY
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: fieldBox.padY
                    clip: true
                    contentWidth: width
                    contentHeight: input.contentHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds

                    TextEdit {
                        id: input

                        Accessible.role: Accessible.EditableText
                        Accessible.name: root.isCreate ? "Describe the widget to create" : root.isOptions ? "Describe what settings to change" : "Describe what to change"

                        width: scroller.width
                        height: Math.max(scroller.height, contentHeight)
                        wrapMode: TextEdit.Wrap
                        font.family: Appearance.font.family
                        font.pixelSize: Appearance.font.size.small
                        renderType: Text.NativeRendering
                        color: Appearance.colour.text
                        selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
                        selectedTextColor: Appearance.colour.text
                        selectByMouse: true

                        onTextChanged: if (root.open)
                            WidgetEditor.setDraft(root.meta.key, root.mode, input.text)

                        onCursorRectangleChanged: {
                            if (cursorRectangle.y < scroller.contentY)
                                scroller.contentY = cursorRectangle.y;
                            else if (cursorRectangle.y + cursorRectangle.height > scroller.contentY + scroller.height)
                                scroller.contentY = cursorRectangle.y + cursorRectangle.height - scroller.height;
                        }

                        Keys.onPressed: event => {
                            if (PasteChord.terminalPaste(event.key, event.modifiers)) {
                                input.paste();
                                event.accepted = true;
                            }
                        }

                        Keys.onEscapePressed: event => {
                            root.dismiss();
                            event.accepted = true;
                        }

                        Keys.onTabPressed: event => {
                            root.cycleTarget();
                            event.accepted = true;
                        }

                        Keys.onReturnPressed: event => {
                            if (event.modifiers & Qt.ShiftModifier) {
                                event.accepted = false;
                                return;
                            }
                            if (root.listening)
                                root.toggleVoice();
                            else
                                root.send();
                            event.accepted = true;
                        }

                        Keys.onEnterPressed: event => {
                            if (event.modifiers & Qt.ShiftModifier) {
                                event.accepted = false;
                                return;
                            }
                            if (root.listening)
                                root.toggleVoice();
                            else
                                root.send();
                            event.accepted = true;
                        }

                        StyledText {
                            visible: input.text === "" && !input.inputMethodComposing
                            Accessible.ignored: !root.listening && !root.processing
                            width: parent.width
                            text: root.listening ? "Listening..." : root.processing ? "Turning speech into text..." : root.isCreate ? "Describe the widget to create..." : root.isOptions ? "Describe what settings to change..." : "Describe what to change..."
                            font.pixelSize: Appearance.font.size.small
                            color: Appearance.colour.textFaint
                            wrapMode: Text.Wrap
                        }
                    }
                }

                Button {
                    id: actionButton

                    Accessible.name: actionButton.words

                    anchors.right: parent.right
                    anchors.rightMargin: fieldBox.btnInset
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: fieldBox.btnInset
                    icon: root.dictating ? "stop" : root.hasText ? "arrow_upward" : "mic"
                    iconFill: root.listening ? 1 : 0
                    style: root.hasText && !root.dictating ? "accent" : "plate"
                    alarm: root.listening
                    size: 0
                    interactive: !root.processing
                    onClicked: root.actionPress()

                    readonly property string words: root.listening ? "Stop dictation" : root.processing ? "Transcribing..." : root.hasText ? `Send with ${root.activeTarget?.name ?? ""}` : "Dictate"

                    HoverHandler {
                        id: actionHover
                    }

                    FloatingTooltip {
                        text: actionButton.words
                        shown: actionHover.hovered
                    }
                }
            }

            Item {
                id: modelRow

                visible: root.targets.length > 0
                width: parent.width
                height: root.targets.length > 1 ? picker.height : singleMark.height

                Item {
                    id: picker

                    readonly property real slot: Math.max(Appearance.sizes.minTarget, Math.round(Appearance.icon.small + Appearance.padding.normal * 2))

                    visible: root.targets.length > 1
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: picker.slot * root.targets.length
                    height: Math.max(Appearance.sizes.minTarget, Math.round(Appearance.font.line.small + Appearance.padding.small * 2))

                    Follow {
                        id: slide

                        speed: Appearance.animation.trackSpeed
                        target: root.selectedIndex * picker.slot
                    }

                    Component.onCompleted: slide.snap()

                    SquircleRect {
                        anchors.fill: parent
                        pill: "place"
                        color: Appearance.colour.fill
                    }

                    SquircleRect {
                        x: slide.value
                        width: picker.slot
                        height: parent.height
                        pill: "place"
                        color: Appearance.colour.fillStrong
                        stroke: Appearance.colour.separator
                        strokeWidth: Appearance.stroke.line
                        visible: root.selectedIndex >= 0 && root.selectedIndex < root.targets.length
                    }

                    Repeater {
                        model: root.targets

                        delegate: Item {
                            id: seg

                            required property var modelData
                            required property int index

                            readonly property real covered: seg.width > 0 ? Math.max(0, 1 - Math.abs(slide.value - seg.x) / seg.width) : 0
                            readonly property real markOpacity: seg.covered > 0.5 ? 1 : segHover.hovered ? 0.85 : 0.45

                            Accessible.role: Accessible.RadioButton
                            Accessible.name: seg.modelData.name
                            Accessible.description: seg.modelData.detail ?? ""
                            Accessible.checkable: true
                            Accessible.checked: seg.index === root.selectedIndex
                            Accessible.onPressAction: root.pickTarget(seg.modelData.id)

                            x: seg.index * picker.slot
                            width: picker.slot
                            height: picker.height

                            Claude {
                                visible: seg.modelData.id === "claude"
                                anchors.centerIn: parent
                                size: Appearance.icon.small
                                colour: Appearance.colour.providerClaude
                                opacity: seg.markOpacity
                            }

                            Antigravity {
                                visible: seg.modelData.id !== "claude"
                                anchors.centerIn: parent
                                size: Appearance.icon.small
                                opacity: seg.markOpacity
                            }

                            HoverHandler {
                                id: segHover
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.pickTarget(seg.modelData.id)
                            }

                            FloatingTooltip {
                                text: seg.modelData.detail ? `${seg.modelData.name} · ${seg.modelData.detail}` : seg.modelData.name
                                shown: segHover.hovered
                            }
                        }
                    }
                }

                Item {
                    id: singleMark

                    Accessible.role: Accessible.Graphic
                    Accessible.name: root.activeTarget?.name ?? ""

                    visible: root.targets.length === 1
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Appearance.icon.small
                    height: Appearance.icon.small

                    Claude {
                        visible: root.activeTarget?.id === "claude"
                        anchors.centerIn: parent
                        size: Appearance.icon.small
                        colour: Appearance.colour.providerClaude
                    }

                    Antigravity {
                        visible: root.activeTarget?.id !== "claude"
                        anchors.centerIn: parent
                        size: Appearance.icon.small
                    }
                }

                StyledText {
                    anchors.right: parent.right
                    anchors.left: picker.visible ? picker.right : singleMark.right
                    anchors.leftMargin: Appearance.padding.normal
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: root.activeTarget ? root.activeTarget.detail : ""
                    color: Appearance.colour.textFaint
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }
            }
        }
    }
}
