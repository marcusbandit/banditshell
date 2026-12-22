pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root

    property string title: ""

    Accessible.role: Accessible.Pane
    Accessible.name: root.title || "Menu"

    property Component body: null

    property string key: ""

    property var warm: []

    readonly property string screenName: QsWindow.window?.screen?.name ?? ""

    readonly property bool focusedHere: {
        const popup = Focus.offStageScreen;
        const known = !!popup && Quickshell.screens.some(s => s.name === popup);
        return (known ? popup : Quickshell.screens[0]?.name ?? "") === root.screenName;
    }

    readonly property int spare: 2

    readonly property var pageModel: {
        const list = [];
        for (let i = 0; i < root.spare; i++)
            list.push({});
        return list.concat(root.warm);
    }

    function pageFor(key: string): int {
        for (let i = 0; i < root.warm.length; i++)
            if (root.warm[i].key === key)
                return root.spare + i;
        for (let i = 0; i < root.spare; i++) {
            const page = pages.itemAt(i);
            if (page && page.heldKey === key && page.pageBody === root.body)
                return i;
        }
        return root.slot < root.spare ? (root.slot + 1) % root.spare : root.lastSpare;
    }

    property int lastSpare: 0

    property real reveal: 0

    property bool dropping: false

    property real docking: 0

    function docks(key: string): bool {
        return key.startsWith("tray:");
    }

    readonly property real cornerRadius: Appearance.rounding.large

    readonly property int configuredWidth: Appearance.sizes.menuWidth

    readonly property real fullWidth: root.shownPage?.fullWidth ?? root.configuredWidth
    readonly property real pagePadding: root.shownPage?.padding ?? Appearance.padding.large
    readonly property real minHeight: root.shownPage?.docked ? 0 : Appearance.sizes.menuMinHeight

    property real available: Appearance.sizes.menuMaxHeight

    property int slot: 0
    property int prevSlot: -1

    property real pageHeight: 0

    property bool unsized: false

    implicitWidth: fullWidth
    implicitHeight: Math.max(root.minHeight, Math.min(Math.min(Appearance.sizes.menuMaxHeight, available), pageHeight + root.pagePadding * 2))

    width: root.dropping ? widen.value : widen.value * reveal
    height: grow.value * (root.dropping ? reveal : 1 - root.docking * (1 - reveal))
    visible: reveal > 0

    onFullWidthChanged: if (root.reveal === 0)
        root.jump(widen, root.fullWidth)

    function jump(travel: Travel, to: real): void {
        travel.velocity = 0;
        travel.value = to;
    }

    Component.onCompleted: widen.snap()

    onImplicitHeightChanged: if (root.unsized) {
        root.unsized = false;
        root.jump(grow, root.implicitHeight);
    }

    onRevealChanged: if (root.reveal === 1)
        root.unsized = false

    onVisibleChanged: {
        if (!root.visible)
            release.restart();
        else
            release.stop();
    }

    Timer {
        id: release

        interval: 15000
        onTriggered: {
            if (root.visible)
                return;
            for (let i = 0; i < root.spare; i++) {
                const page = pages.itemAt(i);
                if (!page)
                    continue;
                page.holds = false;
                page.pageBody = null;
                page.heldKey = "";
            }
            Qt.callLater(gc);
        }
    }

    onBodyChanged: root.swap()

    function swap(): void {
        const next = root.pageFor(root.key);
        const page = pages.itemAt(next);
        if (page) {
            page.pageTitle = root.title;
            page.pageKey = root.key;
            if (root.key !== "")
                page.docked = root.docks(root.key);

            if (!page.warm && (page.heldKey !== root.key || page.pageBody !== root.body)) {
                page.holds = false;
                page.pageBody = null;
                page.pageBody = root.body;
                page.heldKey = root.key;
            } else if (!page.warm) {
                page.rewind();
            }
        }
        if (next < root.spare)
            root.lastSpare = (next + 1) % root.spare;

        const closed = root.reveal === 0;
        fade.value = closed ? 1 : 0;
        fade.target = 1;
        root.unsized = closed;
        if (closed && page?.docked)
            Qt.callLater(root.hold);
        root.prevSlot = root.slot;
        root.slot = next;
        root.opening = root.key !== "";
    }

    function hold(): void {
        root.unsized = false;
    }

    property bool opening: false

    property Item shownPage: null

    onKeyChanged: if (root.key === "")
        root.opening = false

    Travel {
        id: grow

        target: root.implicitHeight
    }

    Travel {
        id: widen

        target: root.fullWidth
    }

    Follow {
        id: fade

        speed: Appearance.animation.revealSpeed
        epsilon: 0.005
    }

    Item {
        anchors.fill: parent
        clip: true

        Repeater {
            id: pages

            model: root.pageModel

            delegate: Item {
                id: page

                required property int index
                required property var modelData

                readonly property bool warm: !!page.modelData.body

                property string pageTitle: ""

                property string pageKey: ""

                property Component pageBody: page.modelData.body ?? null

                readonly property bool current: index === root.slot

                readonly property Item content: bodyLoader.item

                readonly property WheelStep scroller: wheel

                Component.onCompleted: if (page.current)
                    root.shownPage = page

                readonly property bool leaving: index === root.prevSlot && !fade.settled

                readonly property bool live: (root.reveal > 0 || root.opening) && (page.current || page.leaving)

                property string heldKey: ""

                property bool holds: false

                function rewind(): void {
                    view.contentY = 0;
                }

                property bool believed: false

                property bool kept: false

                function keep(): void {
                    page.kept = true;
                }

                onLiveChanged: settle.restart()

                Timer {
                    id: settle

                    interval: Appearance.animation.settle
                    onTriggered: page.believed = page.live
                }

                property bool docked: false

                readonly property real padding: page.docked ? Appearance.padding.normal : Appearance.padding.large
                readonly property real wanted: page.widthHint + page.padding * 2
                readonly property real fullWidth: page.docked ? Math.max(root.configuredWidth * 0.55, Math.min(root.configuredWidth, page.wanted)) : Math.max(root.configuredWidth, page.wanted)

                x: page.padding
                y: page.padding
                width: page.fullWidth - page.padding * 2

                implicitHeight: view.y + view.contentHeight - view.ringRoom

                opacity: current ? fade.value : leaving ? (1 - fade.value) * (1 - fade.value) : 0

                visible: opacity > 0

                z: current ? 1 : 0

                onImplicitHeightChanged: if (current)
                    root.pageHeight = implicitHeight

                readonly property real widthHint: bodyLoader.item && bodyLoader.item.menuWidthHint !== undefined ? Math.max(0, bodyLoader.item.menuWidthHint) : 0

                onCurrentChanged: if (current) {
                    root.shownPage = page;

                    root.pageHeight = implicitHeight;

                    view.contentY = 0;
                }

                onPageBodyChanged: view.contentY = 0

                readonly property bool titled: page.pageTitle !== "" && !page.docked

                readonly property color headingHue: Appearance.hue.of(page.pageKey)

                readonly property string headingIcon: {
                    switch (page.pageKey) {
                    case "audio":
                        return Audio.icon(Audio.volume, Audio.muted);
                    case "network":
                        return Network.icon();
                    case "bluetooth":
                        return Bluetooth.statusIcon();
                    case "brightness":
                        return "brightness_6";
                    default:
                        return "";
                    }
                }

                readonly property bool headingOn: {
                    switch (page.pageKey) {
                    case "audio":
                        return !Audio.muted && Audio.volume > 0;
                    case "network":
                        return Network.linked;
                    case "bluetooth":
                        return Bluetooth.enabled;
                    case "brightness":
                        return Display.levelKnown;
                    default:
                        return false;
                    }
                }

                readonly property bool headingMarked: page.titled && Appearance.hued && page.headingIcon !== "" && page.headingHue.a > 0

                Icon {
                    id: headingMark

                    visible: page.headingMarked
                    anchors.verticalCenter: heading.verticalCenter
                    name: page.headingIcon
                    color: page.headingOn ? page.headingHue : Appearance.colour.textDim
                }

                StyledText {
                    id: heading

                    Accessible.ignored: true

                    x: page.headingMarked ? headingMark.width + Appearance.padding.small : 0
                    visible: page.titled
                    height: page.titled ? implicitHeight : 0
                    text: page.pageTitle.toUpperCase()
                    color: Appearance.colour.textDim
                    font.pixelSize: Appearance.font.size.small
                }

                Separator {
                    id: rule

                    y: heading.height + Appearance.padding.normal
                    width: page.width
                    visible: page.titled
                }

                Flickable {
                    id: view

                    readonly property real overflowSlack: 0.5

                    readonly property real ringRoom: Appearance.padding.hair

                    x: -view.ringRoom
                    y: (page.titled ? rule.y + rule.height + Appearance.padding.normal : page.docked ? 0 : Appearance.padding.normal) - view.ringRoom
                    width: page.width + view.ringRoom * 2

                    height: Math.max(0, root.implicitHeight - page.padding * 2 - y + view.ringRoom)

                    contentHeight: bodyLoader.height + view.ringRoom * 2

                    interactive: page.current && contentHeight > height + overflowSlack

                    clip: contentHeight > height + overflowSlack

                    boundsBehavior: Flickable.StopAtBounds

                    readonly property real fade: Appearance.font.line.normal * 1.5

                    layer.enabled: view.clip
                    layer.effect: ShaderEffect {
                        readonly property vector4d fades: Qt.vector4d(view.atYBeginning ? 0 : view.fade, view.atYEnd ? 0 : view.fade, height, 1)

                        fragmentShader: Qt.resolvedUrl("../../components/edgefade.frag.qsb")
                    }

                    onContentHeightChanged: if (!dragging)
                        returnToBounds()
                    onHeightChanged: if (!dragging)
                        returnToBounds()

                    WheelStep {
                        id: wheel

                        flick: view
                    }

                    Loader {
                        id: bodyLoader

                        x: view.ringRoom
                        y: view.ringRoom
                        width: page.width
                        active: page.warm && (root.focusedHere || page.kept) || page.live || page.holds

                        asynchronous: page.warm && !page.current
                        sourceComponent: page.pageBody

                        onLoaded: {
                            Trace.note("menu body built");
                            if (page.warm)
                                Qt.callLater(page.keep);
                            item.width = Qt.binding(() => page.width);
                            if (item.showing !== undefined) {
                                item.showing = Qt.binding(() => page.believed);
                                page.holds = !page.warm;
                            }
                        }
                    }
                }
            }
        }
    }
}
