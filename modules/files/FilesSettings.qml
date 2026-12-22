pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "keys.js" as Chords

Item {
    id: root

    property bool up: false

    signal dismissed

    Accessible.role: Accessible.Dialog
    Accessible.name: "File browser settings"

    function show(): void {
        root.up = true;
        Qt.callLater(root.forceActiveFocus);
    }

    function close(): void {
        root.rebinding = "";
        root.clash = null;
        root.up = false;
        root.dismissed();
    }

    visible: root.up
    focus: root.up

    property string rebinding: ""

    readonly property var keyNames: Chords.names(Qt)

    function chordOf(event: var): string {
        return Chords.chordOf(Qt, root.keyNames, event.key, event.modifiers, event.text);
    }

    readonly property var labels: ({
            terminal: "Show or hide the terminal",
            preview: "Show or hide the preview panel",
            sidebar: "Show or hide the sidebar",
            hidden: "Show or hide hidden files",
            back: "Back",
            forward: "Forward",
            parent: "Go to the parent folder",
            home: "Go home",
            "focus:grid": "Put the keyboard on the files",
            "focus:preview": "Put the keyboard on the preview",
            "focus:terminal": "Put the keyboard on the terminal",
            left: "Move left",
            right: "Move right",
            up: "Move up",
            down: "Move down",
            first: "First file",
            last: "Last file",
            open: "Open",
            search: "Search this folder or home",
            copypath: "Copy the path",
            all: "Select everything",
            copy: "Copy",
            cut: "Cut",
            paste: "Paste",
            newfolder: "New folder",
            newfile: "New file",
            rename: "Rename",
            trash: "Move to trash",
            destroy: "Delete permanently",
            undo: "Undo the last delete, move, rename or paste",
            properties: "Properties",
            path: "Type a path",
            view: "Switch between icons and list",
            zoomin: "Bigger",
            zoomout: "Smaller",
            zoomreset: "Reset the size",
            refresh: "Refresh",
            settings: "These settings"
        })

    function rowsOf(map: var): var {
        const out = [];
        for (const chord in map)
            out.push({chord: chord, action: map[chord]});

        return out.sort((a, b) => (root.labels[a.action] ?? a.action).localeCompare(root.labels[b.action] ?? b.action));
    }

    property var clash: null

    function mapOf(which: string): var {
        return which === "keys" ? Files.chords : Files.gridKeys;
    }

    function rebind(which: string, from: string, to: string): void {
        if (!to || to === from)
            return;

        const taken = Chords.holder(root.mapOf(which), from, to);
        if (taken) {
            root.clash = {
                which: which,
                from: from,
                to: to,
                taken: root.labels[taken] ?? taken
            };
            return;
        }
        Config.set(`files.${which}`, Chords.moved(root.mapOf(which), from, to));
    }

    function replace(): void {
        const clash = root.clash;
        root.clash = null;
        if (clash)
            Config.set(`files.${clash.which}`, Chords.moved(root.mapOf(clash.which), clash.from, clash.to));
    }

    function restore(which: string): void {
        root.clash = null;
        root.rebinding = "";
        Config.set(`files.${which}`, Config.defaults.files[which]);
    }

    Keys.onPressed: event => {
        if (root.clash) {
            event.accepted = true;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.replace();
            else if (event.key === Qt.Key_Escape)
                root.clash = null;
            return;
        }

        if (root.rebinding) {
            if (event.key === Qt.Key_Control || event.key === Qt.Key_Alt || event.key === Qt.Key_Shift || event.key === Qt.Key_Meta)
                return;
            event.accepted = true;

            if (event.key === Qt.Key_Escape) {
                root.rebinding = "";
                return;
            }

            const cut = root.rebinding.indexOf(":");
            root.rebind(root.rebinding.slice(0, cut), root.rebinding.slice(cut + 1), root.chordOf(event));
            root.rebinding = "";
            return;
        }

        if (event.key === Qt.Key_Escape) {
            root.close();
            event.accepted = true;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colour.scrim

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            onClicked: root.close()
        }
    }

    SquircleRect {
        anchors.centerIn: parent

        implicitWidth: Math.min(root.width - Appearance.padding.huge * 2, Math.max(640, Files.zoomed(640)))
        implicitHeight: Math.min(root.height - Appearance.padding.huge * 2, Math.max(720, Files.zoomed(720)))

        radius: Appearance.rounding.large
        color: Appearance.colour.surfaceSolid
        stroke: Appearance.colour.separator
        strokeWidth: Appearance.stroke.ring

        Row {
            id: header

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Appearance.padding.large

            spacing: Appearance.padding.normal

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: "settings"
                size: Files.zoomed(Appearance.font.iconSize)
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter

                text: "File browser settings"
                Accessible.ignored: true
                font.pixelSize: Files.zoomed(Appearance.font.size.normal)
            }
        }

        Separator {
            id: headRule

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.topMargin: Appearance.padding.normal
        }

        Flickable {
            id: scroller

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: headRule.bottom
            anchors.bottom: parent.bottom
            anchors.margins: Appearance.padding.large

            clip: true
            contentHeight: body.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            readonly property real fade: Files.zoomed(Appearance.font.line.normal) * 1.5

            layer.enabled: scroller.contentHeight > scroller.height
            layer.effect: ShaderEffect {
                readonly property vector4d fades: Qt.vector4d(scroller.atYBeginning ? 0 : scroller.fade, scroller.atYEnd ? 0 : scroller.fade, height, 1)

                fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
            }

            WheelStep {
                flick: scroller
            }

            Column {
                id: body

                width: parent.width
                spacing: Appearance.padding.large

                Setting {
                    width: body.width
                    label: "View"

                    SettingChoice {
                        label: "View"
                        zoom: Files.magnification
                        choices: [
                            {label: "Icons", value: "icons"},
                            {label: "List", value: "list"}
                        ]
                        chosen: Files.view
                        onChose: value => Config.set("files.view", value)
                    }
                }

                Setting {
                    width: body.width
                    label: "Icon and text size"
                    detail: `${Math.round(Files.magnification * 100)}%`

                    Row {
                        spacing: Appearance.padding.small

                        Button {
                            text: "Reset"
                            style: "bare"
                            zoom: Files.magnification
                            interactive: Files.magnification !== 1
                            onClicked: Files.zoom(0)
                        }

                        ButtonPair {
                            actions: [
                                {
                                    text: "Smaller",
                                    enabled: Files.magnification > Files.smallest
                                },
                                {
                                    text: "Bigger",
                                    enabled: Files.magnification < Files.largest
                                }
                            ]
                            primary: -1
                            zoom: Files.magnification
                            onTriggered: index => Files.zoom(index === 0 ? -0.1 : 0.1)
                        }
                    }
                }

                Setting {
                    width: body.width
                    label: "Hidden files"

                    Toggle {
                        Accessible.name: "Hidden files"
                        zoom: Files.magnification
                        checked: Files.showHidden
                        onToggled: Files.setShowHidden(!Files.showHidden)
                    }
                }

                Setting {
                    width: body.width
                    label: "Search reaches"

                    SettingChoice {
                        label: "Search reaches"
                        zoom: Files.magnification
                        choices: [
                            {label: "This folder", value: "folder"},
                            {label: "All of home", value: "home"}
                        ]
                        chosen: FilesFind.scope
                        onChose: value => FilesFind.setScope(value)
                    }
                }

                Setting {
                    width: body.width
                    label: "Results from home"

                    SettingChoice {
                        label: "Results from home"
                        zoom: Files.magnification
                        choices: [
                            {label: "List", value: "list"},
                            {label: "Icons", value: "icons"}
                        ]
                        chosen: Files.searchView
                        onChose: value => Config.set("files.searchView", value)
                    }
                }

                Setting {
                    width: body.width
                    label: "Search caches and the Trash"
                    detail: "Also .git, node_modules, keys and other drives in home"

                    Toggle {
                        Accessible.name: "Search caches and the Trash"
                        zoom: Files.magnification
                        checked: FilesFind.everywhere
                        onToggled: Config.set("files.searchEverywhere", !FilesFind.everywhere)
                    }
                }

                Setting {
                    width: body.width
                    label: "Sort by"

                    SettingChoice {
                        label: "Sort by"
                        zoom: Files.magnification
                        choices: ["name", "mtime", "size", "kind"].map(value => ({
                                    label: Files.sortWords[value].replace(/^\w/, c => c.toUpperCase()),
                                    value: value
                                }))
                        chosen: Files.sort
                        onChose: value => Config.set("files.sort", value)
                    }
                }

                Setting {
                    width: body.width
                    label: "Order"
                    detail: Files.foldersNote

                    SettingChoice {
                        label: "Order"
                        zoom: Files.magnification
                        choices: Files.orderWords.map((words, i) => ({
                                    label: words.replace(/^\w|\b[a-z]\b/g, c => c.toUpperCase()),
                                    value: i === 1
                                }))
                        chosen: Files.reversed
                        onChose: value => Config.set("files.reversed", value)
                    }
                }

                Setting {
                    width: body.width
                    label: "Markdown"

                    SettingChoice {
                        label: "Markdown"
                        zoom: Files.magnification
                        choices: [
                            {label: "Rendered", value: "rendered"},
                            {label: "Source", value: "raw"}
                        ]
                        chosen: Files.markdownRendered ? "rendered" : "raw"
                        onChose: value => Config.set("files.markdown", value)
                    }
                }

                Repeater {
                    model: [
                        {
                            which: "keys",
                            title: "Keys, anywhere in the window"
                        },
                        {
                            which: "grid",
                            title: "Keys, while the files have focus"
                        }
                    ]

                    delegate: Column {
                        id: group

                        required property var modelData

                        Accessible.role: Accessible.Grouping
                        Accessible.name: group.modelData.title

                        width: body.width
                        spacing: Appearance.padding.small

                        Item {
                            width: group.width
                            height: Math.max(heading.implicitHeight, restoring.implicitHeight)

                            StyledText {
                                id: heading

                                Accessible.ignored: true

                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: group.modelData.title
                                font.pixelSize: Files.zoomed(Appearance.font.size.normal)
                            }

                            Button {
                                id: restoring

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Restore defaults"
                                style: "bare"
                                zoom: Files.magnification
                                interactive: !Chords.sameKeys(root.mapOf(group.modelData.which), Config.defaults.files[group.modelData.which])
                                onClicked: root.restore(group.modelData.which)
                            }
                        }

                        SquircleRect {
                            width: group.width
                            height: clashRow.implicitHeight + Appearance.padding.normal * 2
                            visible: !!root.clash && root.clash.which === group.modelData.which

                            radius: Appearance.rounding.small
                            color: Appearance.colour.accentFill
                            stroke: Appearance.colour.accent
                            strokeWidth: Appearance.stroke.ring

                            Row {
                                id: clashRow

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: Appearance.padding.normal
                                spacing: Appearance.padding.normal

                                StyledText {
                                    width: parent.width - clashButtons.width - parent.spacing
                                    anchors.verticalCenter: parent.verticalCenter
                                    wrapMode: Text.Wrap
                                    text: root.clash ? `${root.clash.to} already does "${root.clash.taken}". Replace it?` : ""
                                    font.pixelSize: Files.zoomed(Appearance.font.size.small)
                                }

                                Row {
                                    id: clashButtons

                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Appearance.padding.small

                                    Button {
                                        text: "Cancel"
                                        style: "ring"
                                        zoom: Files.magnification
                                        onClicked: root.clash = null
                                    }

                                    Button {
                                        text: "Replace"
                                        style: "accent"
                                        zoom: Files.magnification
                                        onClicked: root.replace()
                                    }
                                }
                            }
                        }

                        Repeater {
                            model: root.rowsOf(group.modelData.which === "keys" ? Files.chords : Files.gridKeys)

                            delegate: Item {
                                id: binding

                                required property var modelData

                                readonly property string id: `${group.modelData.which}:${binding.modelData.chord}`
                                readonly property bool waiting: root.rebinding === binding.id

                                Accessible.role: Accessible.Button
                                Accessible.name: root.labels[binding.modelData.action] ?? binding.modelData.action
                                Accessible.description: chord.text
                                Accessible.onPressAction: if (binding.enabled)
                                    binding.begin()

                                function begin(): void {
                                    root.clash = null;
                                    root.rebinding = binding.waiting ? "" : binding.id;
                                    root.forceActiveFocus();
                                }

                                width: group.width
                                height: Appearance.sizes.filesRow * 1.2

                                SquircleRect {
                                    anchors.fill: parent

                                    radius: Appearance.rounding.small
                                    color: binding.waiting ? Appearance.colour.accentFill : press.containsMouse ? Appearance.colour.fill : "transparent"
                                    stroke: binding.waiting ? Appearance.colour.accent : "transparent"
                                    strokeWidth: binding.waiting ? Appearance.stroke.ring : 0
                                }

                                StyledText {
                                    anchors.left: parent.left
                                    anchors.leftMargin: Appearance.padding.normal
                                    anchors.right: chord.left
                                    anchors.rightMargin: Appearance.padding.normal
                                    anchors.verticalCenter: parent.verticalCenter

                                    text: root.labels[binding.modelData.action] ?? binding.modelData.action
                                    Accessible.ignored: true
                                    font.pixelSize: Files.zoomed(Appearance.font.size.small)
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    id: chord

                                    Accessible.ignored: true

                                    anchors.right: parent.right
                                    anchors.rightMargin: Appearance.padding.normal
                                    anchors.verticalCenter: parent.verticalCenter

                                    text: binding.waiting ? "press a key…" : binding.modelData.chord
                                    font.pixelSize: Files.zoomed(Appearance.font.size.small)
                                    color: binding.waiting ? Appearance.colour.accent : Appearance.colour.textDim
                                }

                                MouseArea {
                                    id: press

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor

                                    onClicked: binding.begin()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
