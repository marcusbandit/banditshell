pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import "../../services/files-commands.js" as FilesCommands

Item {
    id: root

    property string path: ""
    property var stat: null
    property var folder: null
    property int measuring: 0

    property bool up: false

    Accessible.role: Accessible.Dialog
    Accessible.name: "Properties"

    function show(path: string): void {
        root.path = path;
        root.stat = null;
        root.folder = null;
        root.up = true;
        measurer.running = false;
        root.measuring += 1;
        statter.exec([Files.helper("bs-ls"), "--stat", path]);
    }

    function close(): void {
        root.up = false;
        measurer.running = false;
    }

    visible: root.up

    Process {
        id: statter

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const answer = JSON.parse(text);
                    root.stat = answer.ok ? answer : null;
                    if (answer.ok && answer.kind === "dir" && answer.path === root.path)
                        measurer.exec(FilesCommands.totalsCommand(answer.path, root.measuring));
                } catch (e) {
                    root.stat = null;
                }
            }
        }
    }

    Process {
        id: measurer

        stdout: StdioCollector {
            onStreamFinished: {
                const totals = FilesCommands.totals(text);
                if (totals.token === String(root.measuring))
                    root.folder = totals;
            }
        }
    }

    readonly property var rows: {
        const s = root.stat;
        if (!s)
            return [];

        const f = root.folder;
        const sizes = s.kind !== "dir" ? [{label: "Size", value: Files.humanSize(s.size)}] : [
            {label: "Contains", value: !f ? "calculating…" : f.items === null ? "unknown" : f.items === 1 ? "1 item" : `${f.items.toLocaleString()} items`},
            {label: "Size", value: !f ? "calculating…" : f.bytes === null ? "unknown" : Files.humanSize(f.bytes)}
        ];

        const out = [
            {label: "Where", value: Files.parentOf(s.path)},
            {label: "Kind", value: s.kind === "dir" ? "Folder" : `${s.class}${s.ext ? ` (.${s.ext})` : ""}`},
            ...sizes,
            {label: "Modified", value: TimeFormat.stamp(new Date(s.mtime * 1000))},
            {label: "Owner", value: `${s.owner}:${s.group}`},
            {label: "Mode", value: `${Files.humanMode(s.mode)}  (${s.mode.toString(8)})`}
        ];

        if (s.target)
            out.push({label: "Points at", value: s.target});
        if (!s.readable)
            out.push({label: "Readable", value: "no"});

        return out;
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

        implicitWidth: Math.min(root.width - Appearance.padding.huge * 2, Files.zoomed(520))
        implicitHeight: body.implicitHeight + Appearance.padding.large * 2

        radius: Appearance.rounding.large
        color: Appearance.colour.surfaceSolid
        stroke: Appearance.colour.separator
        strokeWidth: Appearance.stroke.ring

        Column {
            id: body

            anchors.centerIn: parent
            width: parent.width - Appearance.padding.large * 2
            spacing: Appearance.padding.normal

            Row {
                width: parent.width
                spacing: Appearance.padding.normal

                FileMark {
                    anchors.verticalCenter: parent.verticalCenter

                    fileClass: root.stat ? root.stat.class : "unknown"
                    link: root.stat ? root.stat.link : false
                    broken: root.stat ? root.stat.broken : false
                    size: Files.zoomed(Appearance.icon.large)
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Files.zoomed(Appearance.icon.large) - Appearance.padding.normal

                    text: root.stat ? root.stat.name : "…"
                    font.pixelSize: Files.zoomed(Appearance.font.size.normal)
                    elide: Text.ElideMiddle
                }
            }

            Separator {
                width: parent.width
            }

            Repeater {
                model: root.rows

                delegate: Row {
                    id: line

                    required property var modelData

                    Accessible.role: Accessible.StaticText
                    Accessible.name: `${line.modelData.label} ${line.modelData.value}`

                    width: body.width
                    spacing: Appearance.padding.normal

                    StyledText {
                        width: Files.zoomed(Appearance.font.size.small) * 0.6 * 10

                        text: line.modelData.label
                        Accessible.ignored: true
                        font.pixelSize: Files.zoomed(Appearance.font.size.small)
                        color: Appearance.colour.textFaint
                    }

                    StyledText {
                        width: line.width - Files.zoomed(Appearance.font.size.small) * 0.6 * 10 - Appearance.padding.normal

                        text: line.modelData.value
                        Accessible.ignored: true
                        font.pixelSize: Files.zoomed(Appearance.font.size.small)
                        elide: Text.ElideMiddle
                    }
                }
            }
        }
    }
}
