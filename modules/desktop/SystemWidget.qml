pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell.Io
import qs.config
import qs.components
import "load.js" as Load
import "../../services/dies-with-shell.js" as DiesWithShell

DeskWidget {
    id: root

    property bool running: true
    property bool covered: false
    property string showing: "cpu"

    property var lastTimes: null
    property var lastCores: null
    property double lastAt: 0
    property real cpu: 0
    property real cpuTemp: 0
    property string cpuTempPath: ""
    property var cores: []
    property real gpu: 0
    property var gpuInfo: ({
            share: 0,
            vramUsedGb: 0,
            vramTotalGb: 0,
            vramShare: 0,
            tempC: 0,
            name: ""
        })
    property var memory: ({
            share: 0,
            usedGb: 0,
            totalGb: 0,
            availableGb: 0,
            cachedGb: 0,
            swapUsedGb: 0,
            swapTotalGb: 0,
            swapShare: 0
        })
    property var swaps: []

    property string gpuMode: ""
    property string gpuPath: ""
    property var gpuCards: ({})
    property bool gpuResting: false
    readonly property bool gpuWanted: root.gpuMode === "nvidia" && root.running && root.visible && !root.covered
    readonly property bool hasGpu: root.gpuMode !== ""
    readonly property int tileCount: root.hasGpu ? 3 : 2

    readonly property int sampleInterval: 1000
    readonly property int historyLimit: 24
    property double sampleAt: 0
    property real phase: 1
    property int glideTicks: 1
    readonly property bool gliding: root.running && root.visible && !root.covered && !Appearance.still && root.cpuHistory.length >= 2
    property var cpuHistory: []
    property var cpuTempHistory: []
    property var coreHistories: []
    property var gpuHistory: []
    property var vramHistory: []
    property var gpuTempHistory: []
    property var memoryHistory: []
    property var swapHistory: []

    readonly property color cpuTone: Appearance.huedOr(Appearance.hue.processor, Appearance.colour.accent)
    readonly property color gpuTone: Appearance.huedOr(Appearance.hue.graphics, Appearance.colour.accent)
    readonly property color memoryTone: root.memory.share > 0.9 ? Appearance.colour.warning : Appearance.huedOr(Appearance.hue.memory, Appearance.colour.accent)

    readonly property real pad: Appearance.padding.card
    readonly property real column: Math.round(Appearance.font.size.small * 6.6)
    readonly property real largeWidth: Math.round(Appearance.font.size.small * 30)
    readonly property var meters: root.hasGpu ? ["cpu", "gpu", "memory"] : ["cpu", "memory"]

    key: "system"

    function inspectData(): var {
        return {
            showing: root.showing,
            meters: root.meters,
            hasGpu: root.hasGpu,
            gpuMode: root.gpuMode,
            gpuResting: root.gpuResting,
            cpu: root.cpu,
            cpuTemp: root.cpuTemp,
            cores: root.cores,
            gpu: root.gpu,
            gpuInfo: root.gpuInfo,
            memory: root.memory,
            swaps: root.swaps,
            cpuHistory: root.cpuHistory,
            gpuHistory: root.gpuHistory,
            memoryHistory: root.memoryHistory
        };
    }
    fallbackSize: "medium"

    onTapped: (x, y) => {
        if (root.form !== "medium")
            return;
        const step = root.wideColumn + Appearance.padding.normal;
        const at = Math.floor((x - root.pad + Appearance.padding.normal / 2) / step);
        root.showing = root.meters[Math.max(0, Math.min(root.meters.length - 1, at))];
    }

    function sample(): void {
        stat.reload();
        meminfo.reload();
        swapsFile.reload();
        if (root.cpuTempPath !== "")
            cpuTempFile.reload();
        if (root.gpuMode === "file")
            gpuFile.reload();
    }

    function record(): void {
        const cap = root.historyLimit + 1;
        root.cpuHistory = Load.pushHistory(root.cpuHistory, root.cpu, cap);
        root.coreHistories = Load.pushCoreHistories(root.coreHistories, root.cores, cap);
        if (root.cpuTemp > 0)
            root.cpuTempHistory = Load.pushHistory(root.cpuTempHistory, Load.tempShare(root.cpuTemp), cap);
        root.memoryHistory = Load.pushHistory(root.memoryHistory, root.memory.share, cap);
        if (root.memory.swapTotalGb > 0)
            root.swapHistory = Load.pushHistory(root.swapHistory, root.memory.swapShare, cap);
        if (root.hasGpu) {
            root.gpuHistory = Load.pushHistory(root.gpuHistory, root.gpu, cap);
            if (root.gpuInfo.vramTotalGb > 0)
                root.vramHistory = Load.pushHistory(root.vramHistory, root.gpuInfo.vramShare, cap);
            if (root.gpuInfo.tempC > 0)
                root.gpuTempHistory = Load.pushHistory(root.gpuTempHistory, Load.tempShare(root.gpuInfo.tempC), cap);
        }
        root.sampleAt = Date.now();
        root.phase = root.gliding ? 0 : 1;
        if (root.gliding) {
            root.glideTicks = root.ticksFor();
            glide.restart();
        }
    }

    readonly property real wideColumn: Math.max(root.column, Math.floor((root.cellsWide(root.defaultCells) - root.pad * 2 - Appearance.padding.normal * (root.meters.length - 1)) / Math.max(1, root.meters.length)))

    function ticksFor(): int {
        const histories = root.meters.map(which => root.historyOf(which));
        const large = root.form === "large";
        return Load.glideTicks(large && root.showing === "cpu" ? histories.concat(root.coreHistories) : histories, large ? root.largeWidth : root.form === "medium" ? root.wideColumn : root.column, root.historyLimit, Screen.devicePixelRatio, 30);
    }

    onGlidingChanged: if (!root.gliding)
        root.phase = 1
    onFormChanged: if (root.gliding)
        root.glideTicks = root.ticksFor()
    onShowingChanged: if (root.gliding)
        root.glideTicks = root.ticksFor()

    onRunningChanged: {
        if (root.running) {
            root.lastTimes = null;
            root.lastCores = null;
        } else {
            root.close();
        }
    }

    Timer {
        id: glide

        interval: Math.max(1, Math.floor(root.sampleInterval / root.glideTicks))
        repeat: true
        running: root.gliding && root.phase < 1
        onTriggered: root.phase = Load.glidePhase(Date.now() - root.sampleAt, root.sampleInterval, root.glideTicks)
    }

    Process {
        id: gpuProbe

        running: true
        command: ["sh", "-c", "for f in /sys/class/drm/card*/device/gpu_busy_percent; do [ -r \"$f\" ] && printf 'file:%s\\n' \"$f\" && exit 0; done; command -v nvidia-smi >/dev/null 2>&1 && echo nvidia"]
        stdout: StdioCollector {
            onStreamFinished: {
                const reply = text.trim();
                if (reply.startsWith("file:")) {
                    root.gpuPath = reply.slice(5);
                    root.gpuMode = "file";
                } else if (reply === "nvidia") {
                    root.gpuMode = "nvidia";
                }
            }
        }
    }

    Process {
        id: cpuTempProbe

        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case \"$(cat \"$h/name\" 2>/dev/null)\" in coretemp|k10temp|zenpower|cpu_thermal|soc_thermal) for l in \"$h\"/temp*_label; do case \"$(cat \"$l\" 2>/dev/null)\" in 'Package id 0'|Tctl|Tdie) echo \"${l%_label}_input\"; exit 0;; esac; done; [ -e \"$h/temp1_input\" ] && echo \"$h/temp1_input\" && exit 0;; esac; done; for z in /sys/class/thermal/thermal_zone*; do case \"$(cat \"$z/type\" 2>/dev/null)\" in x86_pkg_temp|k10temp|cpu*|soc*) echo \"$z/temp\"; exit 0;; esac; done; [ -e /sys/class/thermal/thermal_zone0/temp ] && echo /sys/class/thermal/thermal_zone0/temp"]
        stdout: StdioCollector {
            onStreamFinished: root.cpuTempPath = text.trim()
        }
    }

    Timer {
        interval: root.sampleInterval
        repeat: true
        running: root.running && root.visible
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    FileView {
        id: stat

        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const at = Date.now();
            if (root.lastTimes && at - root.lastAt < 200)
                return;
            const raw = text();
            const now = Load.cpuTimes(raw);
            const nowCores = Load.coreTimes(raw);
            if (root.lastTimes && now) {
                root.cpu = Load.cpuShare(root.lastTimes, now);
                if (root.lastCores && nowCores)
                    root.cores = Load.coreShares(root.lastCores, nowCores);
                root.record();
            }
            root.lastTimes = now;
            root.lastCores = nowCores;
            root.lastAt = at;
        }
    }

    FileView {
        id: cpuTempFile

        path: root.cpuTempPath
        printErrors: false
        onLoaded: {
            const milli = Number(text().trim());
            if (isFinite(milli) && milli > 0)
                root.cpuTemp = milli / 1000;
        }
    }

    FileView {
        id: meminfo

        path: "/proc/meminfo"
        printErrors: false
        onLoaded: root.memory = Load.memoryDetail(text())
    }

    FileView {
        id: swapsFile

        path: "/proc/swaps"
        printErrors: false
        onLoaded: root.swaps = Load.swapDevices(text())
    }

    FileView {
        id: gpuFile

        path: root.gpuPath
        printErrors: false
        onLoaded: {
            const stats = Load.gpuStats(text());
            if (stats) {
                root.gpu = stats.share;
                root.gpuInfo = stats;
            }
        }
    }

    Process {
        id: gpuReader

        running: root.gpuWanted && !root.gpuResting
        command: DiesWithShell.command(["nvidia-smi", "--query-gpu=index,utilization.gpu,memory.used,memory.total,temperature.gpu,name", "--format=csv,noheader,nounits", `--loop-ms=${root.sampleInterval}`])
        stdout: SplitParser {
            onRead: line => {
                const read = Load.gpuStream(root.gpuCards, line);
                root.gpuCards = read.table;
                if (read.stats) {
                    root.gpu = read.stats.share;
                    root.gpuInfo = read.stats;
                }
            }
        }
        onStarted: root.gpuCards = ({})
        onExited: if (root.gpuWanted) {
            root.gpuResting = true;
            gpuRetry.start();
        }
    }

    Timer {
        id: gpuRetry

        interval: 5000
        onTriggered: root.gpuResting = false
    }

    function labelOf(which: string): string {
        return which === "cpu" ? "CPU" : which === "gpu" ? "GPU" : "Mem";
    }

    function historyOf(which: string): var {
        return which === "cpu" ? root.cpuHistory : which === "gpu" ? root.gpuHistory : root.memoryHistory;
    }

    function toneOf(which: string): color {
        return which === "cpu" ? root.cpuTone : which === "gpu" ? root.gpuTone : root.memoryTone;
    }

    function reading(which: string): real {
        const history = root.historyOf(which);
        return history.length >= 2 ? Load.tipValue(history, root.phase) : which === "cpu" ? root.cpu : which === "gpu" ? root.gpu : root.memory.share;
    }

    small: Item {
        implicitWidth: smallRow.implicitWidth + root.pad * 2
        implicitHeight: smallRow.implicitHeight + Appearance.padding.normal * 2

        Row {
            id: smallRow

            x: root.pad
            y: Appearance.padding.normal
            spacing: Appearance.padding.large

            Repeater {
                model: root.meters

                delegate: Column {
                    id: chip

                    required property string modelData

                    Accessible.role: Accessible.Graphic
                    Accessible.name: `${root.labelOf(chip.modelData)} ${chipValue.text}`

                    spacing: 2

                    Row {
                        id: chipHead

                        spacing: Appearance.padding.small

                        StyledText {
                            anchors.baseline: chipValue.baseline
                            text: root.labelOf(chip.modelData)
                            Accessible.ignored: true
                            color: Appearance.colour.textFaint
                            font.pixelSize: Appearance.font.size.small
                        }

                        StyledText {
                            id: chipValue

                            Accessible.ignored: true

                            text: `${Math.round(root.reading(chip.modelData) * 100)}%`
                            color: Appearance.hued ? root.toneOf(chip.modelData) : Appearance.colour.text
                            font.weight: Font.DemiBold
                        }
                    }

                    Trace {
                        width: chipHead.width
                        height: Math.round(Appearance.font.size.small * 0.9)
                        history: root.historyOf(chip.modelData)
                        phase: root.phase
                        tone: root.toneOf(chip.modelData)
                        fadeLeft: Appearance.padding.small
                        fadeRight: Appearance.padding.small
                        strokeWidth: 1.5
                        filled: false
                    }
                }
            }
        }
    }

    medium: Item {
        id: mediumForm

        implicitWidth: root.meters.length * root.wideColumn + (root.meters.length - 1) * Appearance.padding.normal + root.pad * 2
        implicitHeight: mediumRow.implicitHeight + root.pad * 2

        Row {
            id: mediumRow

            x: root.pad
            y: root.pad
            spacing: Appearance.padding.normal

            Repeater {
                model: root.meters

                delegate: Meter {
                    required property string modelData

                    width: root.wideColumn
                    which: modelData
                }
            }
        }
    }

    large: Item {
        implicitWidth: root.largeWidth + root.pad * 2
        implicitHeight: largeBody.implicitHeight + root.pad * 2

        Column {
            id: largeBody

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.large

            Row {
                id: largeRow

                width: parent.width
                spacing: Appearance.padding.normal

                Repeater {
                    model: root.meters

                    delegate: Meter {
                        id: pick

                        required property string modelData

                        Accessible.role: Accessible.PageTab
                        Accessible.selected: pick.chosen
                        Accessible.onPressAction: if (pick.enabled)
                            root.showing = pick.modelData

                        width: (largeRow.width - largeRow.spacing * (root.meters.length - 1)) / root.meters.length
                        which: modelData
                        chosen: root.showing === modelData

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.showing = pick.modelData
                        }
                    }
                }
            }

            Column {
                visible: root.showing === "cpu"
                width: parent.width
                spacing: Appearance.padding.normal

                Grid {
                    width: parent.width
                    columns: root.cores.length > 16 ? 4 : 3
                    columnSpacing: Appearance.padding.small
                    rowSpacing: Appearance.padding.small

                    Repeater {
                        model: root.showing === "cpu" ? root.cores.length : 0

                        delegate: Item {
                            id: coreCell

                            required property int index

                            readonly property var core: root.cores[coreCell.index] ?? {
                                id: coreCell.index,
                                share: 0
                            }
                            readonly property var hist: root.coreHistories[coreCell.index] || []
                            readonly property real displayed: hist.length >= 2 ? Load.tipValue(hist, root.phase) : coreCell.core.share
                            readonly property color coreTone: displayed > 0.9 ? Appearance.colour.warning : root.cpuTone

                            Accessible.role: Accessible.Graphic
                            Accessible.name: `Core ${coreCell.core.id} ${coreShare.text}`

                            width: (parent.width - parent.columnSpacing * (parent.columns - 1)) / parent.columns
                            height: 54

                            SquircleRect {
                                anchors.fill: parent
                                radius: Appearance.rounding.normal
                                color: Appearance.colour.fill
                            }

                            Trace {
                                id: coreTrace

                                anchors.fill: parent
                                history: coreCell.hist
                                phase: root.phase
                                tone: coreCell.coreTone
                                clipped: true
                                corner: Appearance.rounding.normal
                                strokeWidth: 1.5
                                headroom: coreTrace.strokeWidth / 2
                                footroom: coreTrace.strokeWidth / 2
                                fillTop: 0.16
                                fillMiddle: 0.12
                                fillBottom: 0.08
                            }

                            Item {
                                id: coreHead

                                x: Appearance.padding.small
                                y: Appearance.padding.hair + 2
                                width: parent.width - Appearance.padding.small * 2
                                height: coreIdx.implicitHeight

                                StyledText {
                                    id: coreIdx

                                    Accessible.ignored: true

                                    text: coreCell.core.id < 10 ? `0${coreCell.core.id}` : `${coreCell.core.id}`
                                    color: Appearance.colour.textDim
                                    style: Text.Outline
                                    styleColor: Appearance.colour.scrim
                                    font.pixelSize: Appearance.font.size.small
                                }

                                StyledText {
                                    id: coreShare

                                    Accessible.ignored: true
                                    anchors.right: parent.right
                                    text: `${Math.round(coreCell.displayed * 100)}%`
                                    color: coreCell.displayed > 0.5 ? coreCell.coreTone : Appearance.colour.textDim
                                    style: Text.Outline
                                    styleColor: Appearance.colour.scrim
                                    font.pixelSize: Appearance.font.size.small
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                }

                GraphBlock {
                    width: parent.width
                    visible: root.cpuTemp > 0
                    label: "Temperature"
                    aside: `${Math.round(root.cpuTemp)}°C`
                    history: root.cpuTempHistory
                    tone: root.cpuTemp >= 85 ? Appearance.colour.warning : root.cpuTone
                }
            }

            Column {
                visible: root.showing === "gpu"
                width: parent.width
                spacing: Appearance.padding.normal

                GraphBlock {
                    width: parent.width
                    label: "Utilisation"
                    aside: `${Math.round(root.gpu * 100)}%`
                    history: root.gpuHistory
                    tone: root.gpuTone
                }

                GraphBlock {
                    width: parent.width
                    visible: root.gpuInfo.vramTotalGb > 0
                    label: "VRAM"
                    aside: `${root.gpuInfo.vramUsedGb.toFixed(1)} / ${root.gpuInfo.vramTotalGb.toFixed(1)} GB`
                    history: root.vramHistory
                    tone: root.gpuInfo.vramShare > 0.9 ? Appearance.colour.warning : root.gpuTone
                }

                GraphBlock {
                    width: parent.width
                    visible: root.gpuInfo.tempC > 0
                    label: "Temperature"
                    aside: `${root.gpuInfo.tempC}°C`
                    history: root.gpuTempHistory
                    tone: root.gpuInfo.tempC >= 85 ? Appearance.colour.warning : root.gpuTone
                }
            }

            Column {
                visible: root.showing === "memory"
                width: parent.width
                spacing: Appearance.padding.normal

                GraphBlock {
                    width: parent.width
                    label: "RAM"
                    aside: `${root.memory.usedGb.toFixed(1)} / ${root.memory.totalGb.toFixed(1)} GB`
                    history: root.memoryHistory
                    tone: root.memoryTone
                }

                DetailRow {
                    width: parent.width
                    label: "Available"
                    value: `${root.memory.availableGb.toFixed(1)} GB`
                }

                DetailRow {
                    width: parent.width
                    label: "Cached"
                    value: `${root.memory.cachedGb.toFixed(1)} GB`
                }

                GraphBlock {
                    width: parent.width
                    visible: root.memory.swapTotalGb > 0
                    label: "Swap"
                    aside: `${root.memory.swapUsedGb.toFixed(1)} / ${root.memory.swapTotalGb.toFixed(1)} GB`
                    history: root.swapHistory
                    tone: root.memory.swapShare > 0.8 ? Appearance.colour.warning : Appearance.colour.textDim
                }

                Repeater {
                    model: root.showing === "memory" ? root.swaps : []

                    delegate: DetailRow {
                        required property var modelData

                        width: parent.width
                        label: modelData.name
                        value: `${modelData.usedGb.toFixed(1)} / ${modelData.totalGb.toFixed(1)} GB`
                    }
                }
            }
        }
    }

    component Trace: Item {
        id: traceBox

        property var history: []
        property real phase: 1
        property color tone: Appearance.colour.accent
        property real fadeLeft: Appearance.padding.normal * 1.8
        property real fadeRight: Appearance.padding.normal * 1.4
        property real strokeWidth: 2
        property bool filled: true
        property bool clipped: false
        property real corner: 0
        property real headroom: 2
        property real footroom: 0
        property real fillTop: 0.34
        property real fillMiddle: 0.1
        property real fillBottom: 0
        readonly property real step: Load.trailStep(traceBox.width, root.historyLimit)
        readonly property var cut: Load.trailWindow(traceBox.width, traceBox.step, traceBox.phase, Screen.devicePixelRatio)
        readonly property real span: traceBox.cut.span
        readonly property vector4d window: Qt.vector4d(traceBox.cut.x, 0, traceBox.cut.width, 1)

        ShaderEffectSource {
            id: picture

            sourceItem: art
            hideSource: true
            visible: false
        }

        Loader {
            anchors.fill: parent
            sourceComponent: traceBox.clipped ? clippedEffect : fadedEffect
        }

        Component {
            id: fadedEffect

            ShaderEffect {
                readonly property variant source: picture
                readonly property vector4d crop: traceBox.window
                readonly property vector4d fades: Qt.vector4d(traceBox.fadeLeft, traceBox.fadeRight, width, 0)

                fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
            }
        }

        Component {
            id: clippedEffect

            ShaderEffect {
                readonly property real corner: Math.max(0, Math.min(traceBox.corner, width / 2, height / 2))
                readonly property real power: Appearance.rounding.power
                readonly property vector2d extent: Qt.vector2d(width, height)
                readonly property variant source: picture
                readonly property vector4d crop: traceBox.window
                readonly property vector4d notch: Qt.vector4d(0, 0, 0, 0)

                fragmentShader: Qt.resolvedUrl("../../components/cutoutsquircle.frag.qsb")
            }
        }

        Item {
            id: art

            width: traceBox.span
            height: traceBox.height

            Shape {
                id: traceShape

                y: traceBox.headroom
                width: traceBox.width + traceBox.step
                height: Math.max(2, traceBox.height - traceBox.headroom - traceBox.footroom)
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: "transparent"

                    fillGradient: LinearGradient {
                        x1: 0
                        y1: 0
                        x2: 0
                        y2: traceShape.height

                        GradientStop {
                            position: 0
                            color: Appearance.withAlpha(traceBox.tone, traceBox.fillTop)
                        }

                        GradientStop {
                            position: 0.65
                            color: Appearance.withAlpha(traceBox.tone, traceBox.fillMiddle)
                        }

                        GradientStop {
                            position: 1
                            color: Appearance.withAlpha(traceBox.tone, traceBox.fillBottom)
                        }
                    }

                    PathSvg {
                        path: traceBox.filled ? Load.areaPath(traceBox.history, traceBox.width, traceShape.height, root.historyLimit, traceBox.clipped) : ""
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: traceBox.tone
                    strokeWidth: traceBox.strokeWidth
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathSvg {
                        path: Load.linePath(traceBox.history, traceBox.width, traceShape.height, root.historyLimit)
                    }
                }
            }
        }
    }

    component GraphBlock: Item {
        id: block

        property string label: ""
        property string aside: ""
        property var history: []
        property color tone: Appearance.colour.accent

        Accessible.role: Accessible.Graphic
        Accessible.name: `${block.label} ${block.aside}`

        implicitHeight: blockHead.y + blockHead.height + Appearance.padding.hair + 42 + Appearance.padding.hair

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
        }

        Item {
            id: blockHead

            x: Appearance.padding.normal
            y: Appearance.padding.small
            width: parent.width - Appearance.padding.normal * 2
            height: Math.max(blockLabel.implicitHeight, blockAside.implicitHeight)

            StyledText {
                id: blockLabel

                Accessible.ignored: true

                text: block.label
                color: Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.small
            }

            StyledText {
                id: blockAside

                Accessible.ignored: true

                anchors.right: parent.right
                text: block.aside
                color: Appearance.hued ? block.tone : Appearance.colour.text
                font.pixelSize: Appearance.font.size.small
                font.weight: Font.DemiBold
            }
        }

        Trace {
            x: 0
            y: blockHead.y + blockHead.height + Appearance.padding.hair
            width: parent.width
            height: 42
            history: block.history
            phase: root.phase
            tone: block.tone
        }
    }

    component DetailRow: Item {
        id: infoRow

        property string label: ""
        property string value: ""

        Accessible.role: Accessible.StaticText
        Accessible.name: `${infoRow.label} ${infoRow.value}`

        height: Math.max(rowLabel.implicitHeight, rowValue.implicitHeight)

        StyledText {
            id: rowLabel

            Accessible.ignored: true

            text: infoRow.label
            color: Appearance.colour.textDim
            font.pixelSize: Appearance.font.size.small
        }

        StyledText {
            id: rowValue

            Accessible.ignored: true

            anchors.right: parent.right
            text: infoRow.value
            color: Appearance.colour.text
            font.pixelSize: Appearance.font.size.small
        }
    }

    component Meter: Item {
        id: meterView

        property string which: ""
        property bool chosen: false

        readonly property real inset: Appearance.padding.small

        Accessible.role: Accessible.Graphic
        Accessible.name: `${root.labelOf(meterView.which)} ${meterValue.text}`

        implicitHeight: meterHead.y + meterHead.height + Appearance.padding.hair + 46 + meterView.inset

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill
            opacity: meterView.chosen ? 1 : 0
        }

        Column {
            id: meterHead

            x: meterView.inset
            y: meterView.inset

            StyledText {
                text: root.labelOf(meterView.which)
                Accessible.ignored: true
                color: Appearance.colour.textDim
                font.pixelSize: Appearance.font.size.small
            }

            StyledText {
                id: meterValue

                Accessible.ignored: true
                text: `${Math.round(root.reading(meterView.which) * 100)}%`
                color: Appearance.hued ? root.toneOf(meterView.which) : Appearance.colour.text
                font.pixelSize: Appearance.font.size.normal
                font.weight: Font.DemiBold
            }
        }

        Trace {
            y: meterHead.y + meterHead.height + Appearance.padding.hair
            width: meterView.width
            height: 46
            history: root.historyOf(meterView.which)
            phase: root.phase
            tone: root.toneOf(meterView.which)
            fadeLeft: meterView.inset * 1.8
            fadeRight: meterView.inset * 1.4
        }
    }
}
