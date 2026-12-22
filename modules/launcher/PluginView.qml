pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.controls
import "../../services/plugin-protocol.js" as Protocol
import "../../services/ranking.js" as Ranking
import "search.js" as Search

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: root.view?.title ?? ""

    property string typed: ""

    signal leave(var what)
    signal launch(var what)
    signal back
    signal retitle(string text)

    readonly property var view: PluginHost.page?.view ?? null
    readonly property var source: PluginHost.page?.source ?? null
    readonly property string kind: root.view?.kind ?? ""
    readonly property string viewId: root.view?.id ?? ""

    property string filter: ""
    readonly property var dropdown: root.kind === "list" ? root.view.dropdown ?? null : null
    property string picked: ""
    readonly property string choice: root.picked || (root.dropdown?.value ?? "")
    readonly property var chosen: root.dropdown?.choices.find(c => c.value === root.choice) ?? null
    property int selected: 0
    property int field: 0
    property int actionAt: -1
    property var values: ({})
    property var missing: []
    property string shownId: ""
    property var made: ({})

    readonly property var shown: root.kind === "list" ? Protocol.listed(root.view, root.filter, (label, typed) => Ranking.place(label, typed)) : []
    readonly property var rows: root.source ? root.shown.map(item => root.pageRow(item)) : []
    readonly property var peekRow: root.actionAt < 0 && root.rows[root.selected]?.item.preview ? root.rows[root.selected] : null
    readonly property var actions: root.view?.actions ?? []
    readonly property real rowPitch: Math.max(Appearance.sizes.rowHeight, Appearance.sizes.launcherIcon + Appearance.padding.small * 2)

    onViewChanged: {
        root.picked = "";
        if (!root.view)
            return;
        root.retitle(root.view.title);
        root.values = root.kind === "form" ? Protocol.formValues(root.view, {}) : {};
        root.missing = [];
        if (root.viewId === root.shownId) {
            root.selected = Math.max(0, Math.min(root.selected, root.shown.length - 1));
            root.actionAt = Math.min(root.actionAt, root.actions.length - 1);
            return;
        }
        root.shownId = root.viewId;
        root.made = {};
        root.filter = "";
        root.selected = 0;
        root.field = 0;
        root.actionAt = -1;
        wheel.stop();
        scroller.contentY = 0;
        focusSoon.restart();
    }

    Component.onCompleted: root.viewChanged()

    function pageRow(item: var): var {
        const known = root.made[item.id];
        if (known?.item === item)
            return known.row;
        const row = root.source.rowOf(item, 1);
        row.view = root.viewId;
        if (row.entry)
            row.entry.view = root.viewId;
        if (!item.icon.name && !item.icon.glyph && !item.icon.file)
            Object.assign(row, {
                icon: "chevron_right",
                glyph: "",
                iconSource: row.iconSource === item.image ? row.iconSource : ""
            });
        root.made[item.id] = {
            item: item,
            row: row
        };
        return row;
    }

    function setValue(key: string, value: var): void {
        root.values = Object.assign({}, root.values, {
            [key]: value
        });
        root.missing = root.missing.filter(k => k !== key);
    }

    function targetId(): string {
        return root.kind === "list" ? root.shown[root.selected]?.id ?? root.viewId : root.viewId;
    }

    function run(doing: var, action: string, item: string): void {
        if (Protocol.local(doing) || doing.refusal)
            root.source?.doLocal(doing);
        else
            root.source?.activateIn(item, action, root.viewId);
    }

    function runAction(index: int): void {
        const action = root.actions[index];
        if (action)
            root.run(action, action.id, root.targetId());
        else if (root.kind === "detail")
            root.source?.activateIn(root.viewId, "", root.viewId);
    }

    function runItem(item: var): void {
        const enter = Protocol.enterOf(item);
        if (enter.local)
            root.run(enter.local, "", item.id);
        else
            root.source?.activateIn(item.id, enter.action, root.viewId);
    }

    function submit(): void {
        root.missing = Protocol.formMissing(root.view, root.values);
        if (!root.missing.length)
            root.source?.submit(root.viewId, Protocol.formValues(root.view, root.values));
    }

    function reveal(item: var): void {
        if (!item)
            return;
        const top = item.y + body.y;
        if (top < wheel.goal)
            wheel.scrollTo(top);
        else if (top + item.height > wheel.goal + scroller.height)
            wheel.scrollTo(top + item.height - scroller.height);
    }

    function move(delta: int): void {
        if (root.kind === "list") {
            root.selected = Math.max(0, Math.min(root.shown.length - 1, root.selected + delta));
            root.reveal(listRepeater.itemAt(root.selected));
        } else if (root.kind === "form")
            root.focusField(Math.max(0, Math.min(root.view.fields.length, root.field + delta)));
    }

    function focusField(index: int): void {
        root.field = index;
        const item = fieldRepeater.itemAt(index);
        if (item) {
            item.takeFocus();
            root.reveal(item);
        } else
            submitButton.forceActiveFocus();
    }

    function cycleAction(delta: int): void {
        const count = root.actions.length;
        if (!count)
            return;
        const next = root.actionAt + delta;
        root.actionAt = next >= count ? -1 : next < -1 ? count - 1 : next;
    }

    function openDropdown(): void {
        if (!root.dropdown)
            return;
        const at = pill.mapToItem(root, 0, pill.height);
        sheet.popup(at.x, at.y, root.dropdown.choices.map(c => ({
                    icon: c.value === root.choice ? "check" : "",
                    label: c.title,
                    run: () => root.pickChoice(c.value)
                })), root.dropdown.choices.findIndex(c => c.value === root.choice));
    }

    function pickChoice(value: string): void {
        if (value === root.choice)
            return;
        root.picked = value;
        root.source?.pick(root.viewId, value);
    }

    function claimSheetKey(event: var): bool {
        if (sheet.key(event))
            return true;
        switch (event.key) {
        case Qt.Key_Shift:
        case Qt.Key_Control:
        case Qt.Key_Alt:
        case Qt.Key_Meta:
            break;
        default:
            sheet.close();
            if (event.text && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) && event.text.charCodeAt(0) >= 32) {
                filterInput.insert(filterInput.cursorPosition, event.text);
                root.filter = filterInput.text;
                root.selected = 0;
            }
            break;
        }
        return true;
    }

    function claimChord(event: var): bool {
        const chord = LauncherHotkeys.pressedChord(event);
        if (!chord)
            return false;
        const item = root.kind === "list" ? root.shown[root.selected] : null;
        const own = item ? Protocol.actionOf(item.actions, chord) : null;
        if (own) {
            root.run(own, own.id, item.id);
            return true;
        }
        const at = root.actions.indexOf(Protocol.actionOf(root.actions, chord));
        if (at < 0)
            return false;
        root.runAction(at);
        return true;
    }

    function claimKey(event: var): bool {
        if (sheet.open)
            return root.claimSheetKey(event);
        if (root.dropdown && event.key === Qt.Key_Down && event.modifiers & Qt.AltModifier) {
            root.openDropdown();
            return true;
        }
        const page = scroller.height - Appearance.font.line.normal * 2;
        if (root.kind === "list" && root.actionAt < 0 && root.rows[root.selected]?.card && Search.rowMayClaim(event.key, event.modifiers) && listRepeater.itemAt(root.selected)?.claimRowKey(event))
            return true;
        if (root.claimChord(event))
            return true;
        switch (event.key) {
        case Qt.Key_Down:
            if (root.kind === "detail")
                wheel.scrollTo(wheel.goal + Appearance.font.line.normal * 3);
            else
                root.move(1);
            return true;
        case Qt.Key_Up:
            if (root.kind === "detail")
                wheel.scrollTo(wheel.goal - Appearance.font.line.normal * 3);
            else
                root.move(-1);
            return true;
        case Qt.Key_PageDown:
            wheel.scrollTo(wheel.goal + page);
            return true;
        case Qt.Key_PageUp:
            wheel.scrollTo(wheel.goal - page);
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (root.actionAt >= 0)
                root.runAction(root.actionAt);
            else if (root.kind === "list") {
                if (root.shown[root.selected])
                    root.runItem(root.shown[root.selected]);
            } else if (root.kind === "form")
                root.submit();
            else
                root.runAction(0);
            return true;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            if (root.kind === "form")
                root.move(event.key === Qt.Key_Tab ? 1 : -1);
            else
                root.cycleAction(event.key === Qt.Key_Tab ? 1 : -1);
            return true;
        }
        return false;
    }

    function fieldKey(event: var): void {
        if (event.key === Qt.Key_Escape) {
            root.back();
            event.accepted = true;
        } else if (root.claimKey(event))
            event.accepted = true;
    }

    property Timer focusSoon: Timer {
        interval: 1
        onTriggered: {
            if (root.kind === "list")
                filterInput.forceActiveFocus();
            else if (root.kind === "form")
                root.focusField(0);
        }
    }

    readonly property real footerHeight: root.actions.length || root.kind === "form" ? Appearance.sizes.rowHeight + Appearance.padding.normal * 2 : 0

    implicitHeight: Math.max(Appearance.sizes.rowHeight * 6, scroller.contentHeight + root.footerHeight)

    Item {
        id: filterLine

        visible: root.kind === "list"
        x: Appearance.padding.normal
        width: root.width - Appearance.padding.normal * 2
        height: visible ? Appearance.sizes.rowHeight : 0

        Button {
            id: pill

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !!root.dropdown
            width: Math.min(implicitWidth, Math.round(filterLine.width * 0.4))
            size: 0
            icon: "arrow_drop_down"
            text: root.dropdown?.title ? `${root.dropdown.title}: ${root.chosen?.title ?? ""}` : root.chosen?.title ?? ""
            onClicked: root.openDropdown()
        }

        Icon {
            id: filterIcon

            anchors.verticalCenter: parent.verticalCenter
            name: "filter_list"
            color: Appearance.colour.textFaint
        }

        TextInput {
            id: filterInput

            Accessible.role: Accessible.EditableText
            Accessible.name: filterHint.text || "Filter"
            Accessible.editable: true
            Accessible.searchEdit: true
            Accessible.focusable: true

            anchors.left: filterIcon.right
            anchors.leftMargin: Appearance.padding.normal
            anchors.right: pill.visible ? pill.left : parent.right
            anchors.rightMargin: pill.visible ? Appearance.padding.normal : 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.filter
            font.family: Appearance.font.family
            font.pixelSize: Appearance.font.size.normal
            color: Appearance.colour.text
            selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
            selectedTextColor: Appearance.colour.text
            clip: true
            onTextEdited: {
                root.filter = text;
                root.selected = 0;
            }
            Keys.onPressed: event => root.fieldKey(event)

            StyledText {
                id: filterHint

                Accessible.ignored: true

                anchors.verticalCenter: parent.verticalCenter
                visible: !filterInput.text
                text: root.view?.placeholder ?? ""
                font.pixelSize: Appearance.font.size.normal
                color: Appearance.colour.textFaint
            }
        }
    }

    Flickable {
        id: scroller

        y: filterLine.height
        width: root.width
        height: root.height - root.footerHeight - filterLine.height
        contentHeight: body.implicitHeight + Appearance.padding.large
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        WheelStep {
            id: wheel

            flick: scroller
        }

        Column {
            id: body

            x: Appearance.padding.normal
            y: Appearance.padding.small
            width: scroller.width - Appearance.padding.normal * 2
            spacing: Appearance.padding.normal

            StyledText {
                visible: root.kind === "detail" && text !== ""
                width: body.width
                text: root.view?.text ?? ""
                font.pixelSize: Appearance.font.size.normal
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
            }

            Repeater {
                model: root.kind === "detail" ? root.view.facts : []

                delegate: Row {
                    id: fact

                    required property var modelData

                    width: body.width
                    spacing: Appearance.padding.normal

                    StyledText {
                        width: Math.round(body.width * 0.3)
                        text: fact.modelData.label
                        font.pixelSize: Appearance.font.size.small
                        color: Appearance.colour.textFaint
                        elide: Text.ElideRight
                    }

                    StyledText {
                        width: body.width - Math.round(body.width * 0.3) - Appearance.padding.normal
                        text: fact.modelData.value
                        font.pixelSize: Appearance.font.size.small
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                    }
                }
            }

            StyledText {
                visible: root.kind === "list" && !root.shown.length
                text: root.filter ? `Nothing matches “${root.filter}”` : "Nothing here yet"
                font.pixelSize: Appearance.font.size.normal
                color: Appearance.colour.textFaint
            }

            Repeater {
                id: listRepeater

                model: ScriptModel {
                    values: root.kind === "list" ? root.rows : []
                }

                delegate: Item {
                    id: line

                    required property var modelData
                    required property int index

                    readonly property bool carded: !!line.modelData.card
                    readonly property real fitted: Math.max(root.rowPitch, Math.min(root.rowPitch * 12, card.item?.implicitHeight ?? root.rowPitch))

                    function claimRowKey(event: var): bool {
                        return typeof card.item?.claimKey === "function" && !!card.item.claimKey(event);
                    }

                    width: body.width
                    height: line.modelData.span === 0 ? line.fitted : root.rowPitch * line.modelData.span

                    MenuRow {
                        id: row

                        width: parent.width
                        height: line.height
                        iconSize: Appearance.sizes.launcherIcon
                        rowHeight: root.rowPitch
                        labelSize: Appearance.font.size.normal
                        inlineDetail: true
                        icon: line.carded ? "" : line.modelData.icon
                        glyph: line.carded ? "" : line.modelData.glyph
                        iconSource: line.carded ? "" : line.modelData.iconSource
                        label: line.carded ? "" : line.modelData.label
                        detail: line.carded ? "" : line.modelData.detail
                        selected: line.index === root.selected
                        onActivated: {
                            root.selected = line.index;
                            root.runItem(line.modelData.item);
                        }

                        Row {
                            id: trail

                            spacing: Appearance.padding.small

                            Repeater {
                                model: line.modelData.tags

                                delegate: RowTag {
                                    required property string modelData

                                    anchors.verticalCenter: parent?.verticalCenter
                                    text: modelData
                                }
                            }
                        }
                    }

                    Loader {
                        id: card

                        anchors.fill: row
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.rightMargin: Appearance.padding.normal + (trail.width > 0 ? trail.width + Appearance.padding.normal : 0)
                        active: line.carded
                        sourceComponent: line.modelData.card ?? null
                    }

                    Binding {
                        target: card.item
                        property: "row"
                        value: line.modelData
                        when: card.item !== null
                    }

                    Binding {
                        target: card.item
                        property: "selected"
                        value: row.selected
                        when: card.item !== null
                    }
                }
            }

            Repeater {
                id: fieldRepeater

                model: root.kind === "form" ? root.view.fields : []

                delegate: Column {
                    id: entry

                    required property var modelData
                    required property int index

                    readonly property var value: root.values[entry.modelData.key]
                    readonly property bool lacking: root.missing.includes(entry.modelData.key)
                    readonly property bool typing: entry.modelData.type === "text" || entry.modelData.type === "secret"

                    function takeFocus(): void {
                        if (entry.typing)
                            input.forceActiveFocus();
                        else
                            holder.forceActiveFocus();
                    }

                    function step(by: int): void {
                        const choices = entry.modelData.choices;
                        const at = choices.findIndex(c => c.value === entry.value);
                        root.setValue(entry.modelData.key, choices[(at + by + choices.length) % choices.length].value);
                    }

                    width: body.width
                    spacing: Appearance.padding.small

                    StyledText {
                        Accessible.ignored: !entry.lacking

                        text: entry.lacking ? `${entry.modelData.title} · needed` : entry.modelData.title
                        font.pixelSize: Appearance.font.size.small
                        color: entry.lacking ? Appearance.colour.alarm : Appearance.colour.textFaint
                    }

                    Item {
                        id: holder

                        width: entry.width
                        height: Appearance.sizes.rowHeight
                        activeFocusOnTab: false

                        Keys.onPressed: event => {
                            if (entry.modelData.type === "toggle" && event.key === Qt.Key_Space) {
                                root.setValue(entry.modelData.key, !entry.value);
                                event.accepted = true;
                            } else if (entry.modelData.type === "choice" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Space)) {
                                entry.step(event.key === Qt.Key_Left ? -1 : 1);
                                event.accepted = true;
                            } else
                                root.fieldKey(event);
                        }

                        SquircleRect {
                            anchors.fill: parent
                            radius: Appearance.rounding.small
                            color: Appearance.colour.fill
                            stroke: (input.activeFocus || holder.activeFocus) ? Appearance.colour.chosen : entry.lacking ? Appearance.colour.alarm : "transparent"
                            strokeWidth: Appearance.stroke.ring
                        }

                        TextInput {
                            id: input

                            Accessible.ignored: entry.modelData.type !== "text"
                            Accessible.role: entry.modelData.type === "text" ? Accessible.EditableText : Accessible.Client
                            Accessible.name: entry.modelData.title
                            Accessible.editable: true
                            Accessible.focusable: true

                            visible: entry.typing
                            anchors.fill: parent
                            anchors.leftMargin: Appearance.padding.normal
                            anchors.rightMargin: Appearance.padding.normal
                            verticalAlignment: TextInput.AlignVCenter
                            text: entry.typing ? String(entry.value ?? "") : ""
                            echoMode: entry.modelData.type === "secret" ? TextInput.Password : TextInput.Normal
                            font.family: Appearance.font.family
                            font.pixelSize: Appearance.font.size.normal
                            color: Appearance.colour.text
                            selectionColor: Qt.alpha(Appearance.colour.chosen, 0.3)
                            selectedTextColor: Appearance.colour.text
                            clip: true
                            onTextEdited: root.setValue(entry.modelData.key, text)
                            onActiveFocusChanged: if (activeFocus)
                                root.field = entry.index
                            Keys.onPressed: event => root.fieldKey(event)

                            StyledText {
                                Accessible.ignored: true

                                anchors.verticalCenter: parent.verticalCenter
                                visible: !input.text
                                text: entry.modelData.placeholder
                                font.pixelSize: Appearance.font.size.normal
                                color: Appearance.colour.textFaint
                            }
                        }

                        Item {
                            Accessible.ignored: entry.modelData.type !== "secret"
                            Accessible.role: Accessible.EditableText
                            Accessible.name: entry.modelData.title
                            Accessible.description: "Password, text stays hidden"
                            Accessible.editable: true
                            Accessible.focused: input.activeFocus

                            anchors.fill: parent
                        }

                        Toggle {
                            Accessible.ignored: entry.modelData.type !== "toggle"
                            Accessible.name: entry.modelData.title

                            visible: entry.modelData.type === "toggle"
                            anchors.right: parent.right
                            anchors.rightMargin: Appearance.padding.normal
                            anchors.verticalCenter: parent.verticalCenter
                            checked: !!entry.value
                            onToggled: root.setValue(entry.modelData.key, !entry.value)
                        }

                        Segments {
                            Accessible.ignored: entry.modelData.type !== "choice"
                            Accessible.name: entry.modelData.title

                            visible: entry.modelData.type === "choice"
                            anchors.left: parent.left
                            anchors.leftMargin: Appearance.padding.small
                            anchors.verticalCenter: parent.verticalCenter
                            options: entry.modelData.choices.map(c => c.title)
                            current: Math.max(0, entry.modelData.choices.findIndex(c => c.value === entry.value))
                            onPicked: index => root.setValue(entry.modelData.key, entry.modelData.choices[index].value)
                        }
                    }
                }
            }
        }
    }

    Row {
        id: footer

        visible: root.footerHeight > 0
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Appearance.padding.normal
        x: Appearance.padding.normal
        spacing: Appearance.padding.small

        Button {
            id: submitButton

            visible: root.kind === "form"
            size: 0
            text: root.view?.submit ?? ""
            onClicked: root.submit()
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Space) {
                    root.submit();
                    event.accepted = true;
                } else
                    root.fieldKey(event);
            }
        }

        Repeater {
            model: root.actions

            delegate: Button {
                id: act

                required property var modelData
                required property int index

                size: 0
                icon: act.modelData.icon
                text: act.modelData.chord ? `${act.modelData.title} · ${Protocol.chordLabel(act.modelData.chord)}` : act.modelData.title
                checkable: true
                checked: act.index === root.actionAt
                onClicked: root.runAction(act.index)
                onToggled: root.runAction(act.index)
            }
        }
    }

    ActionSheet {
        id: sheet

        anchors.fill: parent
        z: 10

        Keys.onPressed: event => event.accepted = root.claimSheetKey(event)
        onClosed: filterInput.forceActiveFocus()
    }
}
