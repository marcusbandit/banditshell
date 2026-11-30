import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.components
import qs.components.blob
import qs.modules.panel

PanelWindow {
    id: win

    required property Chassis chassis

    property bool covering: false
    property Item backdrop: null

    property bool hosting: false
    property bool taking: false
    property var hostedBlobs: []

    readonly property Item stage: stage

    readonly property real progress: settle.value
    readonly property bool yielded: settle.value > 0.01

    readonly property real ring: edge.ring

    onCoveringChanged: if (win.covering)
        fade.value = 1

    visible: win.hosting || !win.chassis.bare && (win.covering || win.yielded || fade.value > 0)

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    exclusiveZone: 0

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: win.taking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "banditshell-fullscreen"

    mask: Region {
        item: win.taking ? stage : null
    }

    Follow {
        id: settle

        target: win.covering ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.001
        longestFrame: 0.05
    }

    Follow {
        id: fade

        target: win.covering || win.yielded ? 1 : 0
        speed: Appearance.animation.revealSpeed
        epsilon: 0.01
        longestFrame: 0.05
    }

    Chassis {
        id: edge

        anchors.fill: parent
        visible: !edge.bare
        opacity: fade.value

        backdrop: win.backdrop
        melt: win.progress
        dim: win.progress * 0.9
    }

    Item {
        id: stage

        anchors.fill: parent
        visible: win.hosting

        BlobField {
            anchors.fill: parent

            panels: win.hostedBlobs
            colour: Appearance.colour.surfaceSolid
            content: Qt.vector4d(-width, -height, width * 3, height * 3)
            gap: 0
            band: 0
            frameOn: 0
        }
    }

    DebugOverlay {
        name: "border"
    }
}
