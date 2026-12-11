pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../services/agent-limits.js" as Logic

DeskWidget {
    id: root

    property bool running: true

    readonly property real pad: Appearance.padding.card
    readonly property var providerIds: Logic.chosenProviders(root.stored, AgentLimits.installed, AgentLimits.enabledIds)
    readonly property bool names: root.stored.names !== false
    readonly property var sizeNames: ({
            small: "Small",
            medium: "Medium",
            large: "Large"
        })

    function shownIn(sample: var, size: string): var {
        return Logic.shownProviders(sample ? sample.providers : AgentLimits.readings, root.providerIds, root.stored, size, AgentLimits.nowMs);
    }

    function updatedAt(sample: var): real {
        return sample ? sample.fetchedAt : Logic.oldestReading(Logic.pickReadings(AgentLimits.readings, root.providerIds));
    }

    function paceWords(note: var): string {
        if (!note)
            return "";
        if (note.kind === "ahead")
            return `Take a break for ${note.time}`;
        if (note.kind === "behind")
            return `You wasted ${note.time}`;
        return "Right on pace";
    }

    function tightest(windows: var): var {
        let best = null;
        for (const w of windows ?? []) {
            const left = AgentLimits.remainingFraction(w.usedPercent);
            if (!best || left < best.left)
                best = {
                    left,
                    window: w
                };
        }
        return best;
    }

    key: "limits"

    function inspectData(): var {
        return {
            providerIds: root.providerIds,
            installed: AgentLimits.installed,
            enabledIds: AgentLimits.enabledIds,
            names: root.names,
            fetchedAt: root.updatedAt(null),
            shownProviders: root.shownIn(null, root.form),
            readings: AgentLimits.readings
        };
    }
    fallbackSize: "medium"
    options: {
        const fallback = AgentLimits.installed ?? AgentLimits.enabledIds;
        const rows = Logic.knownProviders().map(p => ({
                    kind: "toggle",
                    key: `provider.${p.id}`,
                    label: p.name,
                    value: fallback.indexOf(p.id) >= 0
                }));
        rows.push({
            kind: "toggle",
            key: "names",
            label: "Provider names",
            value: true
        });
        rows.push({
            kind: "separator"
        });
        rows.push({
            kind: "grid",
            key: "windows",
            columns: root.forms.map(f => ({
                        key: f,
                        label: root.sizeNames[f] ?? f
                    })),
            rows: Logic.windowChoices(Logic.pickReadings(AgentLimits.readings, root.providerIds)).map(w => {
                const value = {};
                for (const f of root.forms)
                    value[f] = Logic.defaultWindowOn(f, w.key);
                return {
                    key: w.key,
                    label: w.label,
                    value
                };
            })
        });
        return rows;
    }
    samples: {
        const soon = minutes => new Date(AgentLimits.nowMs + minutes * 60000).toISOString();
        return {
            "": {
                loading: false,
                fetchedAt: AgentLimits.nowMs - 4 * 60000,
                providers: [
                    {
                        id: "claude",
                        name: "Claude",
                        error: "",
                        primary: [
                            {
                                label: "5-hour",
                                usedPercent: 38,
                                resetsAt: soon(131),
                                durationMins: 300
                            },
                            {
                                label: "Weekly",
                                usedPercent: 21,
                                resetsAt: soon(4 * 1440 + 380),
                                durationMins: 10080
                            }
                        ],
                        extra: [
                            {
                                label: "Weekly · Example model",
                                usedPercent: 9,
                                resetsAt: soon(4 * 1440 + 380),
                                durationMins: 10080
                            }
                        ]
                    },
                    {
                        id: "antigravity",
                        name: "Antigravity",
                        error: "",
                        primary: [
                            {
                                label: "5-hour",
                                usedPercent: 64,
                                resetsAt: soon(52),
                                durationMins: 300
                            },
                            {
                                label: "Weekly",
                                usedPercent: 47,
                                resetsAt: soon(2 * 1440 + 600),
                                durationMins: 10080
                            }
                        ],
                        extra: []
                    },
                    {
                        id: "codex",
                        name: "Codex",
                        error: "",
                        primary: [
                            {
                                label: "5-hour",
                                usedPercent: 12,
                                resetsAt: soon(240),
                                durationMins: 300
                            },
                            {
                                label: "Weekly",
                                usedPercent: 30,
                                resetsAt: soon(3 * 1440 + 200),
                                durationMins: 10080
                            }
                        ],
                        extra: []
                    }
                ]
            }
        };
    }

    Binding {
        target: AgentLimits
        property: "widgetIds"
        value: root.providerIds
        restoreMode: Binding.RestoreNone
    }

    small: Item {
        id: smallFace

        property var sample: null
        readonly property var entries: root.shownIn(smallFace.sample, "small")

        implicitWidth: Math.round(Appearance.font.size.small * 16) + root.pad * 2
        implicitHeight: smallList.implicitHeight + Appearance.padding.normal * 2

        Column {
            id: smallList

            x: root.pad
            y: Appearance.padding.normal
            width: parent.width - root.pad * 2
            spacing: root.names ? Appearance.padding.small : Appearance.padding.normal

            Repeater {
                model: smallFace.entries

                delegate: Column {
                    id: brief

                    required property var modelData

                    readonly property var worst: root.tightest(brief.modelData.windows)

                    width: parent.width
                    spacing: Appearance.padding.hair

                    HoverHandler {
                        id: briefHover
                    }

                    Item {
                        width: parent.width
                        height: briefName.implicitHeight
                        visible: root.names

                        Dot {
                            anchors.verticalCenter: parent.verticalCenter
                            owner: brief.modelData.id
                        }

                        StyledText {
                            id: briefName

                            x: Appearance.padding.normal
                            text: brief.modelData.name
                            font.weight: Font.DemiBold
                        }

                        StyledText {
                            anchors.right: parent.right
                            text: brief.worst ? `${Math.round(brief.worst.left * 100)}%` : "-"
                            color: Appearance.colour.textDim
                        }
                    }

                    Bar {
                        width: parent.width
                        owner: brief.modelData.id
                        share: brief.worst?.left ?? 0
                        pace: brief.worst ? AgentLimits.paceFraction(brief.worst.window.resetsAt, brief.worst.window.durationMins) : -1
                        durationMins: brief.worst?.window.durationMins ?? 0
                        hovered: briefHover.hovered
                    }
                }
            }
        }
    }

    medium: Item {
        id: mediumFace

        property var sample: null

        implicitWidth: root.restWide(Math.round(Appearance.font.size.small * 22) + root.pad * 2)
        implicitHeight: mediumList.implicitHeight + root.pad * 2

        Providers {
            id: mediumList

            entries: root.shownIn(mediumFace.sample, "medium")
            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
        }
    }

    large: Item {
        id: largeFace

        property var sample: null
        readonly property real fetchedAt: root.updatedAt(largeFace.sample)

        implicitWidth: Math.round(Appearance.font.size.small * 26) + root.pad * 2
        implicitHeight: largeBody.implicitHeight + root.pad * 2

        Column {
            id: largeBody

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.large

            Providers {
                width: parent.width
                entries: root.shownIn(largeFace.sample, "large")
            }

            Item {
                width: parent.width
                height: refresh.height

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: !largeFace.sample && AgentLimits.loading ? "Updating" : largeFace.fetchedAt > 0 ? `Updated ${TimeFormat.recent(new Date(largeFace.fetchedAt))}` : ""
                    color: Appearance.colour.textFaint
                    font.pixelSize: Appearance.font.size.small
                }

                Item {
                    id: refresh

                    anchors.right: parent.right
                    width: Math.round(Appearance.font.iconSize * 1.6)
                    height: refresh.width

                    SquircleRect {
                        anchors.fill: parent
                        pill: "object"
                        color: Appearance.colour.fill
                        opacity: refreshHover.hovered ? 1 : 0
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "refresh"
                        size: Appearance.icon.small
                        color: AgentLimits.loading ? Appearance.colour.text : Appearance.colour.textDim
                    }

                    HoverHandler {
                        id: refreshHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: AgentLimits.refresh()
                    }
                }
            }
        }
    }

    component Providers: Column {
        id: list

        property var entries: []

        spacing: Appearance.padding.large

        Repeater {
            model: list.entries

            delegate: Column {
                id: providerBlock

                required property var modelData

                width: list.width
                spacing: Appearance.padding.normal

                Item {
                    width: parent.width
                    height: providerName.implicitHeight
                    visible: root.names

                    Dot {
                        anchors.verticalCenter: parent.verticalCenter
                        owner: providerBlock.modelData.id
                    }

                    StyledText {
                        id: providerName

                        x: Appearance.padding.normal
                        text: providerBlock.modelData.name
                        font.weight: Font.DemiBold
                    }
                }

                StyledText {
                    width: parent.width
                    visible: providerBlock.modelData.windows.length === 0 && providerBlock.modelData.error !== ""
                    text: providerBlock.modelData.error ?? ""
                    color: Appearance.colour.textDim
                    font.pixelSize: Appearance.font.size.small
                    elide: Text.ElideRight
                }

                Repeater {
                    model: providerBlock.modelData.windows

                    delegate: Line {
                        required property var modelData

                        width: providerBlock.width
                        owner: providerBlock.modelData.id
                        window: modelData
                    }
                }
            }
        }
    }

    component Line: Column {
        id: line

        property string owner: ""
        property var window: ({})

        readonly property real share: AgentLimits.remainingFraction(line.window.usedPercent)

        spacing: Appearance.padding.hair

        HoverHandler {
            id: lineHover
        }

        Item {
            width: parent.width
            height: lineValue.implicitHeight

            StyledText {
                anchors.baseline: lineValue.baseline
                width: lineValue.x - Appearance.padding.normal
                text: line.window.label ?? ""
                color: Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.small
                elide: Text.ElideRight
            }

            StyledText {
                id: lineValue

                anchors.right: lineReset.left
                anchors.rightMargin: Appearance.padding.normal
                text: `${Math.round(line.share * 100)}%`
                font.weight: Font.DemiBold
            }

            StyledText {
                id: lineReset

                anchors.right: parent.right
                anchors.baseline: lineValue.baseline
                width: Math.round(Appearance.font.size.small * 3.6)
                horizontalAlignment: Text.AlignRight
                text: AgentLimits.formatReset(line.window.resetsAt)
                color: Appearance.colour.textFaint
                font.pixelSize: Appearance.font.size.small
            }
        }

        Bar {
            width: parent.width
            owner: line.owner
            share: line.share
            pace: AgentLimits.paceFraction(line.window.resetsAt, line.window.durationMins)
            durationMins: line.window.durationMins ?? 0
            hovered: lineHover.hovered
        }
    }

    component Dot: SquircleRect {
        property string owner: ""

        width: Math.round(Appearance.padding.small * 0.75)
        height: width
        pill: "object"
        color: AgentLimits.colorFor(owner)
    }

    component Bar: Item {
        id: bar

        property string owner: ""
        property real share: 0
        property real pace: -1
        property int durationMins: 0
        property bool hovered: false

        height: 4

        Follow {
            id: level

            target: Math.max(0, Math.min(1, bar.share))
            speed: Appearance.animation.trackSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        SquircleRect {
            anchors.fill: parent
            pill: "object"
            color: Appearance.colour.fill
        }

        SquircleRect {
            width: level.value > 0 ? Math.max(bar.height, bar.width * level.value) : 0
            height: bar.height
            pill: "object"
            color: Qt.alpha(AgentLimits.colorFor(bar.owner), 0.85)
        }

        Rectangle {
            visible: bar.pace >= 0 && bar.pace <= 1
            x: Math.max(0, Math.min(bar.width - width, Math.round(bar.width * bar.pace) - 1))
            y: -2
            width: 2
            height: bar.height + 4
            color: Appearance.colour.text
        }

        FloatingTooltip {
            text: root.paceWords(AgentLimits.paceNote(bar.share, bar.pace, bar.durationMins))
            shown: bar.hovered
        }
    }
}
