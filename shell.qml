//@ pragma Env BANDITSHELL_APP = shell
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules
import qs.modules.desktop
import qs.modules.files
import qs.modules.island
import qs.modules.lock
import qs.modules.mixer
import qs.modules.pen
import qs.modules.picker
import qs.modules.tour

ShellRoot {
    readonly property var trace: Trace
    readonly property bool configLoaded: Config.loaded

    onConfigLoadedChanged: Trace.mark("config loaded")
    Component.onCompleted: {
        Trace.mark(Config.loaded ? "shell built, config loaded" : "shell built");
        Host.serving = true;
    }

    readonly property var compositorSync: CompositorSync
    readonly property var idle: Idle
    readonly property var screenTimeApps: UsageApps
    readonly property var screenTimeLimits: UsageLimits
    readonly property var battery: Battery
    readonly property var chargeLimit: ChargeLimit
    readonly property var lid: Lid
    readonly property var startupApps: StartupApps
    readonly property var penButtons: PenButtons
    readonly property var currency: Currency
    readonly property var calculator: Calculator
    readonly property var hyprConfig: HyprConfig
    readonly property var modes: Modes
    readonly property var launcherHotkeys: LauncherHotkeys
    readonly property var workspaceSlide: WorkspaceSlide
    readonly property var activities: Activities
    readonly property var levels: Levels
    readonly property var events: Events

    property var workshopLayouts: null

    Connections {
        target: Host

        function onArrived(): void {
            workshopLayouts = WorkshopLayouts;
        }
    }

    LockScreen {}

    FilesWindow {}

    MixerWindow {}

    PickerState {
        id: picker
    }

    IslandInspector {
        id: islandInspector
    }

    Ipc {
        picker: picker
        inspector: islandInspector
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: scope

            required property ShellScreen modelData

            DesktopWidgets {
                screen: scope.modelData
                reserve: frames.reserve
            }

            ShellWindow {
                id: shellWindow

                screen: scope.modelData
                modeIcon: Modes.icon
                modeName: Modes.current
            }

            TourWindow {
                screen: scope.modelData
                shell: shellWindow
            }

            FrameExclusions {
                id: frames

                screen: scope.modelData
            }

            PickerWindow {
                screen: scope.modelData
                state: picker
            }

            PenOverlay {
                screen: scope.modelData
            }
        }
    }
}
