pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.components
import qs.services
import qs.modules.desktop
import "../services/action-runs.js" as Logic

ShellRoot {
    id: root

    readonly property string shot: Quickshell.env("BANDITSHELL_SHOTS") ?? ""
    readonly property bool live: Quickshell.env("ACTION_RUNS_LIVE") === "1"
    readonly property string fixture: Quickshell.env("ACTION_RUNS_FIXTURE") || Quickshell.shellPath("tests/fixtures/action-runs.json")
    readonly property var sample: ({
            rows: runs
        })
    readonly property var none: ({
            rows: empty
        })

    function fill(text: string): void {
        let data = null;
        try {
            data = JSON.parse(text);
        } catch (e) {
            console.error(`ActionRunsPreview: ${root.fixture} is not JSON`);
            return;
        }
        const rows = Logic.rows(Logic.parse(JSON.stringify(data.reply)), data.tables, data.seen, Logic.epoch(data.now));
        for (const r of rows)
            runs.append(r);
        console.log(`ActionRunsPreview: ${rows.length} rows`);
    }

    ListModel {
        id: runs
    }

    ListModel {
        id: empty
    }

    FileView {
        path: root.fixture
        onLoaded: root.fill(text())
    }

    GlassSource {
        id: glass
    }

    Connections {
        target: root.live ? ActionRuns : null

        function onStateChanged(): void {
            console.log(`ActionRunsPreview: live ${ActionRuns.state}, ${ActionRuns.repos.length} repos, ${ActionRuns.rows.count} rows`);
        }
    }

    ActionRunsWidget {
        id: widget

        output: ""
        backdrop: glass
        visible: false
        running: root.live
    }

    PanelWindow {
        anchors.left: true
        anchors.top: true

        implicitWidth: stage.width
        implicitHeight: stage.height

        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "banditshell-actionrunspreview"

        mask: Region {
            width: 0
            height: 0
        }

        Item {
            id: stage

            width: faces.implicitWidth + Appearance.padding.huge * 2
            height: faces.implicitHeight + Appearance.padding.huge * 2

            SquircleRect {
                anchors.fill: parent
                color: Appearance.colour.surfaceSolid
            }

            Column {
                id: faces

                x: Appearance.padding.huge
                y: Appearance.padding.huge
                spacing: Appearance.padding.huge

                Card {
                    face: widget.small
                    feed: root.sample
                }

                Card {
                    face: widget.small
                    feed: root.none
                }

                Card {
                    face: widget.medium
                    feed: root.sample
                }

                Card {
                    face: widget.medium
                    feed: root.sample
                    scrolled: 150
                }

                Card {
                    face: widget.large
                    feed: root.sample
                }

                Card {
                    visible: root.live
                    face: widget.medium
                    feed: ActionRuns.ready ? ActionRuns : root.none
                }
            }
        }
    }

    Timer {
        interval: Number(Quickshell.env("ACTION_RUNS_SHOT_DELAY") ?? 0) || 2500
        running: root.shot !== ""
        onTriggered: stage.grabToImage(result => {
            result.saveToFile(`${root.shot}/ActionRunsPreview.png`);
            Qt.exit(0);
        })
    }

    component Card: Item {
        id: card

        property Component face
        property var feed
        property real scrolled: 0

        function flickIn(item: Item): Flickable {
            for (const child of item.children) {
                if (child instanceof Flickable)
                    return child;
                const found = card.flickIn(child);
                if (found)
                    return found;
            }
            return null;
        }

        implicitWidth: loader.implicitWidth
        implicitHeight: loader.implicitHeight

        SquircleRect {
            anchors.fill: parent
            color: Appearance.colour.pane
        }

        Loader {
            id: loader

            sourceComponent: card.face
        }

        Binding {
            target: loader.item
            property: "sample"
            value: card.feed
            when: !!loader.item
        }

        Timer {
            interval: 1200
            running: card.scrolled > 0 && !!loader.item
            onTriggered: {
                const flick = card.flickIn(loader.item);
                if (flick)
                    flick.contentY = card.scrolled;
            }
        }
    }
}
