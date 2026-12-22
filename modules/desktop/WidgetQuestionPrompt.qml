pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.components.marks
import qs.services

Item {
    id: root

    property Item widget: null
    property GlassSource backdrop: null
    property rect area: Qt.rect(0, 0, 0, 0)
    property point anchor: Qt.point(0, 0)

    readonly property var job: root.widget ? WidgetEditor.activeJobs[root.widget.key] ?? null : null
    readonly property bool open: root.widget !== null && root.job !== null && root.job.status === "question"
    readonly property bool blocking: !!(root.job?.blockingRequest)
    readonly property var questions: root.job?.questions ?? []
    readonly property int questionCount: root.questions.length > 0 ? root.questions.length : 1
    readonly property real pad: Appearance.padding.normal
    readonly property real edge: Appearance.padding.normal
    readonly property real panelWidth: Math.min(Math.round(Appearance.font.size.small * 38), Math.max(300, root.area.width - root.edge * 2))
    readonly property real maxListHeight: Math.max(160, Math.round(root.area.height * 0.58))
    readonly property real leftEdge: root.area.x + root.edge
    readonly property real topEdge: root.area.y + root.edge
    readonly property real rightEdge: root.area.x + root.area.width - root.edge
    readonly property real bottomEdge: root.area.y + root.area.height - root.edge
    readonly property real panelX: Math.max(root.leftEdge, Math.min(root.anchor.x + panel.width > root.rightEdge ? root.anchor.x - panel.width : root.anchor.x, root.rightEdge - panel.width))
    readonly property real panelY: Math.max(root.topEdge, Math.min(root.anchor.y + panel.height > root.bottomEdge ? root.anchor.y - panel.height : root.anchor.y, root.bottomEdge - panel.height))

    property var pickedOptions: ({})
    property var typedAnswers: ({})

    readonly property var combinedAnswers: {
        const out = [];
        for (let i = 0; i < root.questionCount; i++) {
            const typed = String(root.typedAnswers[i] || "").trim();
            const picked = root.pickedOptions[i] || [];
            if (picked.length > 0 && typed)
                out.push(`${picked.join(", ")} (${typed})`);
            else if (picked.length > 0)
                out.push(picked.join(", "));
            else
                out.push(typed);
        }
        return out;
    }
    readonly property bool canSend: !root.blocking && root.combinedAnswers.some(a => a !== "")

    signal closed

    function resetDraft(): void {
        root.pickedOptions = ({});
        root.typedAnswers = ({});
    }

    function toggleOption(qIndex: int, label: string, multi: bool): void {
        const next = Object.assign({}, root.pickedOptions);
        const cur = (next[qIndex] || []).slice();
        const at = cur.indexOf(label);
        if (multi) {
            if (at >= 0)
                cur.splice(at, 1);
            else
                cur.push(label);
            next[qIndex] = cur;
        } else {
            next[qIndex] = at >= 0 ? [] : [label];
        }
        root.pickedOptions = next;
    }

    function setTyped(qIndex: int, value: string): void {
        const next = Object.assign({}, root.typedAnswers);
        next[qIndex] = value;
        root.typedAnswers = next;
    }

    function dismiss(): void {
        if (!root.widget)
            return;
        root.resetDraft();
        root.closed();
    }

    function send(): void {
        if (!root.canSend || !root.widget)
            return;
        if (WidgetEditor.answerQuestions(root.widget.key, root.combinedAnswers))
            root.dismiss();
    }

    visible: root.open

    onOpenChanged: {
        if (root.open) {
            root.resetDraft();
        } else if (root.widget) {
            root.resetDraft();
            root.closed();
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
        Accessible.name: `${root.job?.widgetLabel || "Widget"} question`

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
                height: Math.max(headerRow.implicitHeight, headerControls.height)

                Row {
                    id: headerRow

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - headerControls.width - Appearance.padding.small
                    spacing: Appearance.padding.small

                    Claude {
                        visible: root.job?.targetId === "claude"
                        anchors.verticalCenter: parent.verticalCenter
                        size: Appearance.icon.small
                        colour: Appearance.colour.providerClaude
                    }

                    Antigravity {
                        visible: root.job?.targetId === "gemini"
                        anchors.verticalCenter: parent.verticalCenter
                        size: Appearance.icon.small
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.job?.widgetLabel || "Widget"
                        Accessible.ignored: true
                        color: Appearance.colour.text
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.questions.length > 1 ? `${root.questions.length} questions` : "Question"
                        color: Appearance.colour.textFaint
                        font.pixelSize: Appearance.font.size.small
                    }
                }

                Row {
                    id: headerControls

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Appearance.padding.hair

                    Item {
                        Accessible.role: Accessible.Button
                        Accessible.name: "Open thread in T3 Code"
                        Accessible.onPressAction: if (root.widget)
                            WidgetEditor.openThread(root.widget.key)

                        visible: !!(root.job?.link)
                        width: Math.round(Appearance.font.iconSize * 1.5)
                        height: width

                        SquircleRect {
                            anchors.fill: parent
                            pill: "object"
                            color: Appearance.colour.fill
                            opacity: openLinkHover.hovered ? 1 : 0
                        }

                        Icon {
                            anchors.centerIn: parent
                            name: "open_in_new"
                            size: Appearance.icon.small
                            color: openLinkHover.hovered ? Appearance.colour.text : Appearance.colour.textFaint
                        }

                        HoverHandler {
                            id: openLinkHover
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.widget)
                                WidgetEditor.openThread(root.widget.key)
                        }

                        FloatingTooltip {
                            text: "Open thread in T3 Code"
                            shown: openLinkHover.hovered
                        }
                    }

                    Item {
                        Accessible.role: Accessible.Button
                        Accessible.name: "Close"
                        Accessible.onPressAction: root.dismiss()

                        width: Math.round(Appearance.font.iconSize * 1.5)
                        height: width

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
            }

            Flickable {
                id: listView

                width: parent.width
                height: Math.min(questionsColumn.implicitHeight, root.maxListHeight)
                clip: true
                contentWidth: width
                contentHeight: questionsColumn.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: questionsColumn

                    width: listView.width
                    spacing: Appearance.padding.large

                    Repeater {
                        model: root.questions.length > 0 ? root.questions : [
                            {
                                question: root.job?.lastMessage || "Reply to the agent",
                                header: "",
                                multiSelect: false,
                                options: []
                            }
                        ]

                        delegate: Column {
                            id: qItem

                            required property var modelData
                            required property int index

                            readonly property var opts: qItem.modelData.options ?? []
                            readonly property var chosenList: root.pickedOptions[qItem.index] ?? []

                            width: questionsColumn.width
                            spacing: Appearance.padding.small

                            StyledText {
                                width: parent.width
                                text: root.questions.length > 1 ? `${qItem.index + 1}. ${qItem.modelData.question}` : qItem.modelData.question
                                color: Appearance.colour.text
                                wrapMode: Text.Wrap
                            }

                            Flow {
                                visible: qItem.opts.length > 0
                                width: parent.width
                                spacing: Appearance.padding.small

                                Repeater {
                                    model: qItem.opts

                                    delegate: Button {
                                        id: optBtn

                                        required property var modelData

                                        text: optBtn.modelData.label
                                        Accessible.description: optBtn.interactive ? optBtn.modelData.description || "" : "Unavailable"
                                        style: "plate"
                                        size: 0
                                        checkable: true
                                        interactive: !root.blocking
                                        checked: qItem.chosenList.indexOf(optBtn.modelData.label) >= 0
                                        onToggled: root.toggleOption(qItem.index, optBtn.modelData.label, !!qItem.modelData.multiSelect)

                                        HoverHandler {
                                            id: optHover
                                        }

                                        FloatingTooltip {
                                            text: optBtn.modelData.description || ""
                                            shown: optHover.hovered && (optBtn.modelData.description || "") !== ""
                                        }
                                    }
                                }
                            }

                            Item {
                                id: answerBox

                                visible: !root.blocking
                                width: parent.width
                                height: Math.max(Appearance.sizes.minTarget, Math.round(Appearance.font.line.small + Appearance.padding.small * 2))

                                SquircleRect {
                                    anchors.fill: parent
                                    radius: Appearance.rounding.small
                                    color: answerInput.activeFocus ? Appearance.colour.fillStrong : Appearance.colour.fill
                                    stroke: answerInput.activeFocus ? Appearance.colour.separator : "transparent"
                                    strokeWidth: Appearance.stroke.line
                                }

                                MouseArea {
                                    Accessible.ignored: true

                                    anchors.fill: parent
                                    cursorShape: Qt.IBeamCursor
                                    onPressed: mouse => {
                                        answerInput.forceActiveFocus();
                                        mouse.accepted = false;
                                    }
                                }

                                TextInput {
                                    id: answerInput

                                    Accessible.role: Accessible.EditableText
                                    Accessible.name: qItem.modelData.question
                                    Accessible.description: qItem.opts.length > 0 ? "Or type a custom answer" : "Type your answer"

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.margins: Appearance.padding.normal
                                    clip: true
                                    font.family: Appearance.font.family
                                    font.pixelSize: Appearance.font.size.small
                                    renderType: Text.NativeRendering
                                    color: Appearance.colour.text
                                    selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
                                    selectedTextColor: Appearance.colour.text
                                    selectByMouse: true
                                    text: root.typedAnswers[qItem.index] ?? ""
                                    onTextEdited: root.setTyped(qItem.index, answerInput.text)
                                    onAccepted: if (root.canSend)
                                        root.send()
                                    Keys.onEscapePressed: event => {
                                        root.dismiss();
                                        event.accepted = true;
                                    }
                                }

                                StyledText {
                                    anchors.left: answerInput.left
                                    anchors.right: answerInput.right
                                    anchors.verticalCenter: answerInput.verticalCenter
                                    visible: answerInput.text === "" && !answerInput.inputMethodComposing
                                    Accessible.ignored: true
                                    text: qItem.opts.length > 0 ? "Or type a custom answer..." : "Type your answer..."
                                    color: Appearance.colour.textFaint
                                    font.pixelSize: Appearance.font.size.small
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: sendRow.implicitHeight

                Row {
                    id: sendRow

                    anchors.right: parent.right
                    spacing: Appearance.padding.small

                    Button {
                        visible: root.blocking && !!(root.job?.link)
                        icon: "open_in_new"
                        text: "Open in T3"
                        style: "plate"
                        size: 0
                        onClicked: {
                            if (root.widget)
                                WidgetEditor.openThread(root.widget.key);
                            root.dismiss();
                        }
                    }

                    Button {
                        visible: !root.blocking
                        icon: "arrow_upward"
                        text: root.questions.length > 1 ? "Send answers" : "Send answer"
                        style: "accent"
                        size: 0
                        interactive: root.canSend
                        onClicked: root.send()
                    }
                }
            }
        }
    }
}
