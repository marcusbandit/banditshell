pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import "catalogue.js" as Catalogue

Column {
    id: root

    readonly property string label: Catalogue.labelOf(root.row)

    property var row: ({})
    property bool joinedAbove: false
    property bool joinedBelow: false
    property bool looseAbove: false
    property bool looseBelow: false
    property string prefix: ""

    signal opened

    readonly property bool loose: frame.loose
    readonly property bool trails: offerFlow.visible

    readonly property string key: root.row.k ?? ""
    readonly property string kind: root.row.kind ?? ""
    readonly property var value: root.key ? SettingsState.v(root.key) : undefined
    readonly property bool off: !!root.row.dis && !!root.row.dis(SettingsState)
    readonly property bool bad: !!root.row.bad && !!root.row.bad(SettingsState)
    readonly property bool says: root.off || root.bad || root.kind === "button" || Catalogue.FACTUAL.indexOf(root.key) >= 0
    readonly property string stateText: root.says ? String(Catalogue.val(root.row.state, SettingsState) ?? "") : ""
    readonly property string pendingText: String(Catalogue.val(root.row.pending, SettingsState) ?? "")
    readonly property var offer: Catalogue.val(root.row.offer, SettingsState) ?? null
    readonly property var heldText: Catalogue.val(root.row.held, SettingsState) ?? null
    readonly property bool held: root.heldText !== null
    readonly property bool typing: root.kind === "text" && (controls.item?.editing ?? false)
    readonly property var combos: root.row.keys ? SettingsKeys.combosFor(root.row.keys) : []
    readonly property bool layered: !!root.row.layer && !root.prefix && (root.kind !== "toggle" || !!root.value) && !root.off
    readonly property var choices: {
        if (root.kind !== "choice" && root.kind !== "seg")
            return [];
        const list = Catalogue.options(root.row, SettingsState);
        if (root.value !== undefined && root.value !== "" && !list.some(o => Catalogue.same(o[0], root.value)))
            list.push([root.value, Catalogue.cased(root.row, String(root.value))]);
        return list;
    }
    readonly property bool resettable: !!root.key && SettingsState.resettable(root.key)
    readonly property var fallback: root.resettable ? SettingsState.defaultOf(root.key) : undefined
    readonly property bool changed: !root.off && !root.held && Catalogue.changed(root.value, root.fallback)
    readonly property bool wide: !root.held && (root.kind === "seg" || root.kind === "slider")
    readonly property bool flashing: !!SettingsView.flash && !!root.row.uid && SettingsView.flash.uid === root.row.uid

    width: parent ? parent.width : 0

    function set(next: var): void {
        SettingsState.set(root.key, next);
    }

    function options(): var {
        const gone = Catalogue.val(root.row.unavailable, SettingsState) ?? [];
        return root.choices.filter(o => !gone.some(u => Catalogue.same(u, o[0])));
    }

    function actionsFor(list: var): var {
        return list.map(o => ({
                    icon: "radio_button_unchecked",
                    label: String(o[1]),
                    run: () => root.set(o[0])
                }));
    }

    function wornIn(list: var): int {
        return list.findIndex(o => Catalogue.same(o[0], root.value));
    }

    function reset(): void {
        frame.pulse();
        SettingsState.reset(root.key);
    }

    function ask(x: real, y: real): void {
        if (root.held)
            return;
        const list = root.options();
        const actions = root.actionsFor(list);
        if (root.kind === "toggle")
            actions.push({
                icon: root.value ? "toggle_off" : "toggle_on",
                label: root.value ? "Turn off" : "Turn on",
                run: () => root.set(!root.value)
            });
        if (root.changed)
            actions.push({
                icon: "restart_alt",
                label: "Reset to default",
                apart: actions.length > 0,
                run: () => root.reset()
            });
        if (actions.length > 0)
            SettingsView.askMenuAt(frame, x, y, actions, root.wornIn(list));
    }

    function openChoices(): void {
        const list = root.options();
        SettingsView.askMenu(controls.visible && controls.width > 0 ? controls : frame, root.actionsFor(list), root.wornIn(list));
    }

    function activate(): void {
        if (root.off || root.held)
            return;
        if (root.kind === "toggle")
            root.set(!root.value);
        else if (root.kind === "choice")
            root.openChoices();
        else if (root.kind === "text" || root.kind === "secret")
            controls.item?.take?.();
    }

    SettingsRowFrame {
        id: frame

        width: root.width
        prefix: root.prefix
        label: Catalogue.labelOf(root.row)
        detail: Catalogue.sentence(root.stateText)
        detailColour: root.bad ? Appearance.colour.alarm : Appearance.colour.textDim
        detailLines: root.row.lines ?? 3
        card: true
        joinedAbove: root.joinedAbove
        joinedBelow: (root.joinedBelow || layer.open) && !root.trails
        looseAbove: root.looseAbove
        looseBelow: root.looseBelow
        pending: root.pendingText
        off: root.off
        changed: root.changed
        resetTip: root.changed ? `reset to ${String(Catalogue.show(root.row, root.fallback, SettingsState)) || "empty"}` : ""
        flashStamp: root.flashing ? SettingsView.flash.at : 0
        interactive: !root.held && (root.kind === "toggle" || root.kind === "choice")
        below: root.wide ? (root.kind === "seg" ? segControl : sliderControl) : null
        onActivated: root.activate()
        onAsked: (x, y) => root.ask(x, y)
        onPointed: SettingsView.hovered = root.row
        onResetAsked: root.reset()
        onOpened: root.opened()

        Row {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.combos.length > 0 && !root.prefix
            spacing: Appearance.padding.small

            Repeater {
                model: root.combos

                delegate: Item {
                    id: alternative

                    required property string modelData

                    anchors.verticalCenter: parent.verticalCenter
                    width: hintText.implicitWidth + Appearance.padding.normal
                    height: hintText.implicitHeight + Appearance.padding.small

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small
                        color: Appearance.colour.fill
                    }

                    StyledText {
                        id: hintText

                        anchors.centerIn: parent
                        text: SettingsKeys.hint(alternative.modelData)
                        color: Appearance.colour.textDim
                    }
                }
            }
        }

        Loader {
            id: controls

            anchors.verticalCenter: parent.verticalCenter
            visible: !!item
            sourceComponent: root.held ? heldControl : ({
                    toggle: toggleControl,
                    slider: readingControl,
                    step: stepControl,
                    choice: choiceControl,
                    text: textControl,
                    secret: secretControl,
                    path: pathControl,
                    button: buttonControl
                })[root.kind] ?? null
        }

        SettingsTool {
            id: extra

            anchors.verticalCenter: parent.verticalCenter
            visible: !!root.row.extra && !root.prefix
            icon: root.row.extra?.icon ?? ""
            tip: root.row.extra?.tip ?? ""
            onClicked: SettingsActions.run(root.row.extra.act, root.row, extra)
        }
    }

    Item {
        parent: frame
        x: (controls.parent?.x ?? 0) + controls.x + controls.width - width
        y: frame.height - Appearance.padding.small
        width: Math.min(Math.max(controls.width, 200), frame.inner - frame.leadWidth)
        height: 0
        visible: places.active
        z: 1

        Loader {
            id: places

            readonly property int count: places.item?.shown.length ?? 0

            width: parent.width
            active: !!root.row.places

            sourceComponent: SettingsPlaces {
                width: places.width
                active: root.typing
                query: root.typing ? controls.item.draft : ""
                saved: String(root.value ?? "")
                uid: root.row.uid ?? ""
                onPicked: text => controls.item.choose(text)
            }
        }
    }

    Flow {
        id: offerFlow

        width: root.width
        visible: !!root.offer && !root.off && !(places.item?.wanted ?? false)
        leftPadding: frame.padX
        rightPadding: frame.padX
        topPadding: Appearance.padding.small
        bottomPadding: Appearance.padding.small
        spacing: Appearance.padding.normal

        StyledText {
            width: Math.min(implicitWidth, parent.width - parent.leftPadding - parent.rightPadding)
            height: Math.max(implicitHeight, Appearance.button.height(0))
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
            text: root.offer?.text ?? ""
            color: root.offer?.alarm ? Appearance.colour.alarm : Appearance.colour.text
        }

        Repeater {
            model: root.offer?.buttons ?? []

            delegate: SettingsButton {
                required property var modelData
                text: modelData[0]
                onClicked: root.set(modelData[1])
            }
        }
    }

    Item {
        id: layer

        readonly property bool open: root.layered

        width: root.width
        height: unroll.value * (layerRows.height + layerRows.y)
        visible: height > 0.5
        clip: unroll.value < 1

        Follow {
            id: unroll

            target: layer.open ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        Loader {
            id: layerRows

            y: 2
            width: root.width
            active: !!root.row.layer && (layer.open || unroll.value > 0)
            source: Qt.resolvedUrl("SettingsRows.qml")
            onLoaded: {
                item.width = Qt.binding(() => layerRows.width);
                item.rows = Qt.binding(() => root.row.layer ?? []);
                item.joinedAbove = true;
                item.joinedBelow = Qt.binding(() => root.joinedBelow);
            }
        }
    }

    Component {
        id: heldControl

        StyledText {
            text: Catalogue.sentence(String(root.heldText))
            color: Appearance.colour.textDim
        }
    }

    Component {
        id: toggleControl

        Toggle {
            Accessible.name: root.label

            zoom: 1.15
            checked: !!root.value
            enabled: !root.off
            onToggled: root.set(!root.value)
        }
    }

    Component {
        id: segControl

        SettingsSegments {
            Accessible.name: root.label

            options: root.choices.map(o => String(o[1]))
            swatches: root.row.swatches ? root.choices.map(o => Appearance.roleColour(String(o[0]))) : []
            current: root.wornIn(root.choices)
            onPicked: i => root.set(root.choices[i][0])
        }
    }

    Component {
        id: readingControl

        StyledText {
            text: Catalogue.sentence(Catalogue.format(root.row, Number(root.value ?? 0), SettingsState))
            color: Appearance.colour.textDim
        }
    }

    Component {
        id: sliderControl

        SettingsTrack {
            id: track

            Accessible.name: root.label

            value: Number(root.value ?? 0)
            from: Catalogue.val(root.row.min, SettingsState)
            to: Catalogue.val(root.row.max, SettingsState)
            step: root.row.step ?? 1
            onHeldChanged: SettingsView.sliding = track.held
            Component.onDestruction: if (track.held)
                SettingsView.sliding = false
            onMoved: v => root.set(v)
        }
    }

    Component {
        id: stepControl

        SettingsStepper {
            Accessible.name: root.label
            value: Number(root.value ?? 0)
            from: Catalogue.val(root.row.min, SettingsState)
            to: Catalogue.val(root.row.max, SettingsState)
            step: root.row.step ?? 1
            text: Catalogue.sentence(Catalogue.format(root.row, Number(root.value ?? 0), SettingsState))
            enabled: !root.off
            onMoved: v => root.set(v)
        }
    }

    Component {
        id: choiceControl

        Row {
            spacing: Appearance.padding.small

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(frame.inner - 40, 340, implicitWidth)
                text: String(root.choices.find(o => Catalogue.same(o[0], root.value))?.[1] ?? root.value ?? "") || "Not set"
                color: Appearance.colour.textDim
                elide: Text.ElideMiddle
            }

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "unfold_more"
                color: Appearance.colour.textDim
            }
        }
    }

    Component {
        id: textControl

        SettingsField {
            id: textField

            Accessible.name: root.label

            implicitWidth: Math.max(140, Math.min(frame.inner, Math.ceil(Math.max(valueWidth.advanceWidth, placeholderWidth.advanceWidth)) + Appearance.padding.normal * 2 + 2))
            implicitHeight: 40
            placeholderColour: Appearance.colour.textDim
            text: String(root.value ?? "")
            placeholder: root.row.placeholder ?? ""
            mono: !!root.row.mono
            alarm: root.bad
            enabled: !root.off
            steps: places.count > 0
            pick: places.item?.chosen ?? ""
            onStepped: by => places.item.step(by)
            onCommitted: t => root.set(t)

            TextMetrics {
                id: valueWidth

                font.family: textField.mono ? Appearance.sizes.filesTerminalFont : Appearance.font.family
                font.pixelSize: Appearance.font.size.small
                text: textField.draft
            }

            TextMetrics {
                id: placeholderWidth

                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.size.small
                text: textField.placeholder
            }
        }
    }

    Component {
        id: secretControl

        SettingsSecret {
            Accessible.name: root.label
            text: String(root.value ?? "")
            alarm: root.bad
            enabled: !root.off
            onEdited: t => root.set(t)
        }
    }

    Component {
        id: pathControl

        SettingsPathEdit {
            Accessible.name: root.label
            path: String(root.value ?? "")
            readOnly: !!root.row.ro
            onCommitted: p => root.set(p)
        }
    }

    Component {
        id: buttonControl

        SettingsButton {
            size: 0
            text: String(Catalogue.val(root.row.btn, SettingsState) ?? "")
            interactive: !root.off
            onClicked: SettingsActions.run(root.row.act, root.row, root)
        }
    }
}
