pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.modules.panel
import qs.services

Scope {
    id: root

    readonly property int grace: 10000
    property bool rebuilt: false

    PersistentProperties {
        id: kept

        reloadableId: "filesWindow"

        property bool shown: false
    }

    function follow(): void {
        if (Files.windowOpen) {
            release.stop();
            loader.active = true;
        } else if (kept.shown) {
            release.restart();
        }
    }

    Component.onCompleted: root.follow()

    Connections {
        target: Files

        function onWindowOpenChanged(): void {
            root.follow();
        }
    }

    Timer {
        id: release

        interval: root.grace
        onTriggered: {
            kept.shown = false;
            root.rebuilt = true;
            loader.active = false;
            loader.activeAsync = true;
        }
    }

    LazyLoader {
        id: loader

        activeAsync: true

        FloatingWindow {
            id: win

            title: Files.windowTitle

            color: Appearance.colour.surfaceSolid

            implicitWidth: Appearance.sizes.filesWidth
            implicitHeight: Appearance.sizes.filesHeight

            visible: false

            property bool opened: root.rebuilt

            function follow(): void {
                if (Files.windowOpen)
                    win.opened = true;
                win.visible = Files.windowOpen;
            }

            Component.onCompleted: win.follow()

            Timer {
                interval: 9000
                running: !win.opened

                onTriggered: {
                    Trace.begin("files warm");
                    Files.refreshPlaces();
                    win.opened = true;
                }
            }

            TraceFrames {
                label: "files"
            }

            Connections {
                target: Files

                function onWindowOpenChanged(): void {
                    win.follow();
                }
            }

            onVisibleChanged: {
                if (!win.visible && Files.windowOpen) {
                    Files.hide();
                    return;
                }

                if (win.visible) {
                    kept.shown = true;
                    face.forceActiveFocus();
                }
            }

            Loader {
                anchors.fill: parent

                active: win.opened && Files.helpersMissing
                sourceComponent: HelpersMissing {}
            }

            Loader {
                id: face

                anchors.fill: parent

                focus: true
                active: win.opened && !Files.helpersMissing
                asynchronous: !win.visible
                sourceComponent: FilesFace {}

                onLoaded: if (!win.visible) {
                    Trace.note("built");
                    Qt.callLater(() => face.item?.warm());
                }
            }

            DebugOverlay {
                name: "files"
            }
        }
    }
}
