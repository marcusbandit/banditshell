pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../services/agent-limits.js" as Logic
import "../../services/widget-options.js" as Options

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

    function surplusColor(base: color, level: int): color {
        return Appearance.saturate(base, level);
    }

    function tightest(windows: var): var {
        let best = null;
        for (const w of windows ?? []) {
            const left = AgentLimits.remainingFraction(w.usedPercent);
            const overuse = Math.max(0, Number(w.overuse) || 0);
            const surplus = Math.max(0, Number(w.surplus) || 0);
            const score = overuse > 0 ? -overuse : left + surplus;
            if (!best || score < best.score)
                best = {
                    left,
                    overuse,
                    surplus,
                    score,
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
        const rows = [];
        rows.push({
            kind: "chips",
            key: "provider",
            choices: Logic.knownProviders().map(p => ({
                        key: p.id,
                        label: p.name,
                        value: fallback.indexOf(p.id) >= 0
                    }))
        });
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
            label: "Limits",
            columns: root.forms.map(f => ({
                        key: f,
                        label: root.sizeNames[f] ?? f
                    })),
            rows: Options.grouped(Logic.windowChoices(Logic.pickReadings(AgentLimits.readings, root.providerIds)).map(w => {
                const value = {};
                for (const f of root.forms)
                    value[f] = Logic.defaultWindowOn(f, w.key);
                return {
                    key: w.key,
                    label: w.label,
                    value
                };
            }))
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

                    Accessible.role: Accessible.Graphic
                    Accessible.name: `${brief.modelData.name} ${briefLeft.text}`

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
                            Accessible.ignored: true
                            font.weight: Font.DemiBold
                        }

                        StyledText {
                            id: briefLeft

                            Accessible.ignored: true
                            anchors.right: parent.right
                            text: {
                                if (!brief.worst)
                                    return "-";
                                if (brief.worst.overuse > 0) {
                                    const pct = Math.round(brief.worst.overuse * 100);
                                    return pct > 0 ? `-${pct}%` : "0%";
                                }
                                return `${Math.round((brief.worst.left + brief.worst.surplus) * 100)}%`;
                            }
                            color: {
                                if (!brief.worst)
                                    return Appearance.colour.textDim;
                                if (brief.worst.overuse > 0)
                                    return Appearance.colour.overuse[0];
                                if (Math.round((brief.worst.left + brief.worst.surplus) * 100) > 100)
                                    return root.surplusColor(AgentLimits.colorFor(brief.modelData.id), Math.max(1, Math.ceil(brief.worst.surplus)));
                                return Appearance.colour.textDim;
                            }
                        }
                    }

                    Bar {
                        width: parent.width
                        owner: brief.modelData.id
                        share: brief.worst?.left ?? 0
                        overuse: brief.worst?.overuse ?? 0
                        surplus: brief.worst?.surplus ?? 0
                        pace: brief.worst ? AgentLimits.paceFraction(brief.worst.window.resetsAt, brief.worst.window.durationMins) : -1
                        durationMins: brief.worst?.window.durationMins ?? 0
                        segments: brief.worst && Logic.windowKind(brief.worst.window) === "weekly" ? 7 : 0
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

                    Accessible.role: Accessible.Button
                    Accessible.name: "Refresh"
                    Accessible.onPressAction: if (refresh.enabled)
                        AgentLimits.refresh()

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

                Accessible.role: Accessible.Grouping
                Accessible.name: providerBlock.modelData.name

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
                        Accessible.ignored: true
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
        readonly property real overuse: Math.max(0, Number(line.window.overuse) || 0)
        readonly property int overusePercent: Math.round(line.overuse * 100)
        readonly property real surplus: Math.max(0, Number(line.window.surplus) || 0)
        readonly property int totalPercent: Math.round((line.share + line.surplus) * 100)
        readonly property bool hasSurplus: line.overuse <= 0 && line.totalPercent > 100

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
                text: line.overuse > 0 ? (line.overusePercent > 0 ? `-${line.overusePercent}%` : "0%") : `${line.totalPercent}%`
                color: line.overuse > 0 ? Appearance.colour.overuse[0] : line.hasSurplus ? root.surplusColor(AgentLimits.colorFor(line.owner), Math.max(1, Math.ceil(line.surplus))) : Appearance.colour.text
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
            overuse: line.overuse
            surplus: line.surplus
            pace: AgentLimits.paceFraction(line.window.resetsAt, line.window.durationMins)
            durationMins: line.window.durationMins ?? 0
            segments: Logic.windowKind(line.window) === "weekly" ? 7 : 0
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

    component Bar: PaceBar {
        id: bar

        property string owner: ""
        property int durationMins: 0
        property real surplus: 0

        Accessible.role: Accessible.Graphic
        Accessible.name: bar.note
        Accessible.ignored: bar.note === ""

        readonly property int fullSurplusDays: Math.max(0, Math.ceil(surplusLevel.value) - 1)
        readonly property real surplusDay: Math.max(0, surplusLevel.value - bar.fullSurplusDays)
        readonly property real surplusWidth: bar.surplusDay > 0 ? Math.min(bar.width, Math.max(bar.height * 3, bar.width * bar.surplusDay)) : 0

        function surplusTone(level: int): color {
            return root.surplusColor(bar.tint, level);
        }

        tint: AgentLimits.colorFor(owner)
        note: Logic.paceWords(AgentLimits.paceNote(share + surplus - overuse, pace, durationMins))

        Follow {
            id: surplusLevel

            target: Math.max(0, bar.surplus)
            speed: Appearance.animation.trackSpeed
            epsilon: 0.002
            startsAtTarget: true
        }

        SquircleRect {
            visible: bar.overuse <= 0 && bar.fullSurplusDays > 0
            anchors.fill: parent
            pill: "object"
            color: bar.surplusTone(bar.fullSurplusDays)
        }

        SquircleRect {
            visible: bar.overuse <= 0 && bar.surplusWidth > 0
            width: bar.surplusWidth
            height: bar.height
            pill: "object"
            color: bar.surplusTone(bar.fullSurplusDays + 1)
        }

        Rectangle {
            visible: bar.overuse <= 0 && bar.surplusWidth > 0 && bar.surplusWidth < bar.width - 2
            x: Math.round(bar.surplusWidth) - 1
            width: 2
            height: bar.height
            color: Appearance.colour.surfaceSolid
        }

        Rectangle {
            visible: bar.overuse <= 0 && bar.surplusWidth > 0 && bar.pace >= 0 && bar.pace <= 1
            x: bar.mark
            y: -2
            width: 2
            height: bar.height + 4
            color: Appearance.colour.text
        }
    }
}
