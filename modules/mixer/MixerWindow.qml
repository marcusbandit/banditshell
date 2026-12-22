pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.modules.panel
import qs.services

Scope {
    id: root

    readonly property string windowTitle: "banditshell-mixer"
    readonly property int wide: Math.round(Appearance.sizes.launcherWidth * 1.15)
    readonly property int tall: Math.round(Appearance.sizes.launcherWidth * 0.85)
    readonly property int grace: 10000

    PersistentProperties {
        id: kept

        reloadableId: "mixerWindow"

        property bool shown: false
    }

    readonly property var rules: [
        {
            lua: "float = true",
            legacy: "float on"
        },
        {
            lua: `size = { ${root.wide}, ${root.tall} }`,
            legacy: `size ${root.wide} ${root.tall}`
        },
        {
            lua: "center = true",
            legacy: "center on"
        }
    ]

    function installRules(): void {
        Hypr.windowRule(root.windowTitle, root.rules);
    }

    function follow(): void {
        if (Mixer.windowOpen) {
            release.stop();
            loader.active = true;
        } else if (kept.shown) {
            release.restart();
        }
    }

    Component.onCompleted: {
        root.installRules();
        root.follow();
    }

    Connections {
        target: Hypr

        function onConfigReloaded(): void {
            root.installRules();
        }

        function onParserKnownChanged(): void {
            root.installRules();
        }
    }

    Connections {
        target: Mixer

        function onWindowOpenChanged(): void {
            root.follow();
        }
    }

    Timer {
        id: release

        interval: root.grace
        onTriggered: {
            kept.shown = false;
            loader.active = false;
            Qt.callLater(gc);
        }
    }

    LazyLoader {
        id: loader

        active: false

        FloatingWindow {
            id: win

            title: root.windowTitle
            color: Appearance.colour.surfaceSolid
            implicitWidth: root.wide
            implicitHeight: root.tall
            visible: Mixer.windowOpen

            onVisibleChanged: {
                if (!win.visible && Mixer.windowOpen)
                    Mixer.hide();
                if (win.visible) {
                    kept.shown = true;
                    body.forceActiveFocus();
                }
            }

            Item {
                id: body

                Accessible.role: Accessible.Pane
                Accessible.name: "Volume mixer"

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (sheet.open) {
                        sheet.key(event);
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_Escape) {
                        Mixer.hide();
                        event.accepted = true;
                        return;
                    }
                    event.accepted = view.claimKey(event);
                }

                MixerView {
                    id: view

                    anchors.fill: parent
                    anchors.margins: Appearance.padding.large
                    live: win.visible
                    showsSelection: false
                    onAsks: (item, actions, x, y) => {
                        const at = item.mapToItem(sheet, x, y);
                        sheet.popup(at.x, at.y, actions);
                    }
                }

                ActionSheet {
                    id: sheet

                    anchors.fill: parent
                    z: 10
                    onClosed: body.forceActiveFocus()
                }
            }

            DebugOverlay {
                name: "mixer"
            }
        }
    }
}
