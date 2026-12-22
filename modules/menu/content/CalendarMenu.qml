pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import qs.modules.controls

Column {
    id: root

    readonly property int columns: 7
    readonly property int rows: 6

    readonly property real gutter: TimeFormat.weekNumbers ? Math.round(Appearance.font.size.small * 2.5) : 0
    readonly property real cell: Math.max(Appearance.sizes.minTarget, (root.width - root.gutter) / root.columns)

    readonly property date today: clock.date

    property bool showing: false

    property int shownYear: new Date().getFullYear()
    property int shownMonth: new Date().getMonth()

    onShowingChanged: if (!root.showing) {
        const now = new Date();
        root.shownYear = now.getFullYear();
        root.shownMonth = now.getMonth();
        root.slide = 0;
        root.cursor = now;
    }

    property date cursor: new Date()

    function aim(): void {
        if (root.cursor.getFullYear() === root.shownYear && root.cursor.getMonth() === root.shownMonth)
            return;
        const last = new Date(root.shownYear, root.shownMonth + 1, 0).getDate();
        root.cursor = new Date(root.shownYear, root.shownMonth, Math.min(root.cursor.getDate(), last));
    }

    function steer(key: int): bool {
        const step = key === Qt.Key_Left ? -1 : key === Qt.Key_Right ? 1 : key === Qt.Key_Up ? -root.columns : key === Qt.Key_Down ? root.columns : 0;
        if (key === Qt.Key_PageUp || key === Qt.Key_PageDown) {
            root.page(key === Qt.Key_PageDown ? 1 : -1);
            root.glide();
            return true;
        }
        if (step === 0)
            return false;
        const to = new Date(root.cursor.getFullYear(), root.cursor.getMonth(), root.cursor.getDate() + step);
        if (to.getMonth() !== root.shownMonth)
            return false;
        root.cursor = to;
        return true;
    }

    readonly property bool showingToday: root.shownYear === root.today.getFullYear() && root.shownMonth === root.today.getMonth()

    signal relit

    function turnTo(day: date): void {
        const delta = (day.getFullYear() * 12 + day.getMonth()) - (root.shownYear * 12 + root.shownMonth);
        if (delta === 0)
            return;
        root.page(delta);
        root.glide();
    }

    readonly property var usageTones: [Appearance.colour.fill, Appearance.colour.fillStrong, Appearance.colour.fillStronger]

    property real slide: 0

    readonly property int gestureSign: Config.values.calendar.rightGoesForward ? 1 : -1

    spacing: Appearance.padding.normal

    WallClock {
        id: clock

        precision: WallClock.Minutes

        enabled: root.visible
    }

    function page(delta: int): void {
        const to = new Date(root.shownYear, root.shownMonth + delta, 1);
        root.shownYear = to.getFullYear();
        root.shownMonth = to.getMonth();
        root.slide += delta * months.width;
        root.aim();
    }

    function glide(): void {
        settle.value = root.slide;
    }

    function home(): void {
        root.cursor = root.today;

        const delta = (root.today.getFullYear() * 12 + root.today.getMonth()) - (root.shownYear * 12 + root.shownMonth);
        if (delta === 0)
            return;
        if (Math.abs(delta) === 1) {
            root.page(delta);
            root.glide();

            root.relit();
            return;
        }
        root.shownYear = root.today.getFullYear();
        root.shownMonth = root.today.getMonth();
        root.slide = 0;
        settle.value = 0;
        root.relit();
    }

    function poke(x: real, y: real): void {

        if (y < 0)
            return;
        const strip = x - root.slide;
        const paneIx = Math.floor(strip / months.width);
        const col = Math.max(0, Math.min(root.columns - 1, Math.floor((strip - paneIx * months.width - root.gutter) / root.cell)));
        const row = Math.min(root.rows - 1, Math.floor(y / root.cell));
        const first = new Date(root.shownYear, root.shownMonth + paneIx, 1);
        const lead = TimeFormat.weekdayLead(first);
        const day = new Date(first.getFullYear(), first.getMonth(), 1 - lead + row * root.columns + col);

        root.turnTo(day);
    }

    Item {
        id: heading

        Accessible.role: Accessible.Button
        Accessible.name: monthName.text
        Accessible.onPressAction: if (heading.enabled)
            root.home()

        width: parent.width
        height: Math.max(Appearance.sizes.minTarget, monthName.implicitHeight)

        SquircleRect {
            anchors.fill: parent
            radius: Appearance.rounding.normal
            color: Appearance.colour.fill

            opacity: homeFade.value

            Follow {
                id: homeFade

                target: homeTap.pressed || (homeTap.containsMouse && !todayPill.hovered && !previous.hovered && !next.hovered) ? 1 : 0
                speed: Appearance.animation.revealSpeed
                epsilon: Appearance.animation.fadeEpsilon
                startsAtTarget: true
            }
        }

        MouseArea {
            id: homeTap

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.home()
        }

        StyledText {
            id: monthName

            Accessible.ignored: true

            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.small
            anchors.verticalCenter: parent.verticalCenter

            text: TimeFormat.dateText(new Date(root.shownYear, root.shownMonth, 1), "month")
            font.pixelSize: Appearance.font.size.normal
            font.bold: true
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Appearance.padding.small

            Button {
                id: todayPill

                visible: !root.showingToday
                text: "Today"

                onClicked: root.home()
            }

            Button {
                id: previous

                Accessible.name: "Previous month"

                style: "bare"
                icon: "chevron_left"

                HoverTip {
                    text: "Previous month"
                }

                onClicked: {
                    root.page(-1);
                    root.glide();
                }
            }

            Button {
                id: next

                Accessible.name: "Next month"

                style: "bare"
                icon: "chevron_right"

                HoverTip {
                    text: "Next month"
                }

                onClicked: {
                    root.page(1);
                    root.glide();
                }
            }
        }
    }

    Item {
        id: initials

        width: parent.width
        height: childrenRect.height

        Repeater {
            model: TimeFormat.weekOrder

            delegate: StyledText {
                required property int index
                required property int modelData

                x: root.gutter + index * root.cell
                width: root.cell
                horizontalAlignment: Text.AlignHCenter

                text: TimeFormat.weekdayInitial(modelData)
                Accessible.ignored: true
                font.pixelSize: Appearance.font.size.small
                color: Appearance.colour.textFaint
            }
        }
    }

    Item {
        id: months

        readonly property bool keyable: true

        function steer(key: int): bool {
            return root.steer(key);
        }

        readonly property int cursorIndex: TimeFormat.weekdayLead(new Date(root.shownYear, root.shownMonth, 1)) + root.cursor.getDate() - 1

        width: parent.width
        height: root.cell * root.rows

        MouseArea {
            id: pager

            Accessible.ignored: true

            property real fromX: 0
            property real fromY: 0
            property real startSlide: 0

            property real originTravel: 0

            property bool paging: false
            property bool spent: false

            property real velocity: 0

            property real lastTravel: 0

            anchors.fill: parent

            anchors.topMargin: -(initials.height + root.spacing * 2)

            preventStealing: true

            cursorShape: pager.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

            function begin(): void {
                pager.startSlide = root.slide;
                pager.originTravel = 0;
                pager.lastTravel = 0;
                pager.paging = false;
                pager.spent = false;
                pager.velocity = 0;
            }

            function advance(dx: real, dy: real): void {
                if (pager.spent)
                    return;

                const travel = dx * root.gestureSign;
                const step = travel - pager.lastTravel;
                pager.lastTravel = travel;
                pager.velocity += (step - pager.velocity) * 0.4;

                if (!pager.paging) {

                    if (Math.abs(travel) < Config.values.control.dragThreshold && Math.abs(dy) < Config.values.control.dragThreshold)
                        return;

                    if (Math.abs(dy) > Math.abs(travel)) {
                        pager.spent = true;
                        return;
                    }

                    pager.paging = true;

                    pager.originTravel = travel;
                    pager.startSlide = root.slide;
                    return;
                }

                root.slide = Math.max(-months.width, Math.min(months.width, pager.startSlide + (travel - pager.originTravel)));
            }

            function settle(): void {
                if (pager.paging) {

                    const half = Math.abs(root.slide) > months.width / 2;
                    const onward = root.slide * pager.velocity > 0 && Math.abs(pager.velocity) >= Config.values.control.flickVelocity;
                    if (half || onward)
                        root.page(root.slide > 0 ? -1 : 1);
                    root.glide();
                }
                pager.paging = false;
                pager.spent = false;
            }

            onPressed: mouse => {

                scroll.finish();

                pager.fromX = pager.x + mouse.x;
                pager.fromY = pager.y + mouse.y;
                pager.begin();
            }

            onPositionChanged: mouse => {
                if (pager.pressed)
                    pager.advance(pager.x + mouse.x - pager.fromX, pager.y + mouse.y - pager.fromY);
            }

            onReleased: {

                if (!pager.paging && !pager.spent)
                    root.poke(pager.fromX, pager.fromY);

                pager.settle();
            }

            onCanceled: {

                if (pager.paging)
                    root.glide();
                pager.paging = false;
                pager.spent = false;
            }

            onWheel: wheel => {
                if (!scroll.feed(wheel))
                    return;

                wheel.accepted = pager.paging || (!pager.spent && Math.abs(scroll.dx) >= Math.abs(scroll.dy));
            }

            ScrollGesture {
                id: scroll

                armed: !pager.pressed

                onBegan: pager.begin()
                onMoved: (dx, dy) => pager.advance(dx, dy)
                onEnded: pager.settle()
            }
        }

        Item {
            id: viewport

            anchors.fill: parent
            clip: true

            Item {
                z: 1
                x: root.gutter + (months.cursorIndex % root.columns) * root.cell + root.slide + Appearance.padding.small / 2
                y: Math.floor(months.cursorIndex / root.columns) * root.cell + Appearance.padding.small / 2
                width: root.cell - Appearance.padding.small
                height: width

                FocusMark {
                    shown: months.activeFocus
                }
            }

            Repeater {
                model: [-1, 0, 1]

                delegate: Item {
                    id: pane

                    required property int modelData

                    readonly property date first: new Date(root.shownYear, root.shownMonth + pane.modelData, 1)

                    readonly property int lead: TimeFormat.weekdayLead(pane.first)

                    readonly property int todayIndex: pane.first.getFullYear() === root.today.getFullYear() && pane.first.getMonth() === root.today.getMonth() ? pane.lead + root.today.getDate() - 1 : -1

                    readonly property real glow: relight.value

                    x: pane.modelData * months.width + root.slide
                    width: months.width
                    height: months.height

                    Connections {
                        target: root

                        function onRelit(): void {
                            if (pane.todayIndex >= 0)
                                relight.value = 0;
                        }
                    }

                    Follow {
                        id: relight

                        target: 1
                        speed: Appearance.animation.settleSpeed
                        epsilon: Appearance.animation.fadeEpsilon
                        startsAtTarget: true
                    }

                    Repeater {
                        model: TimeFormat.weekNumbers ? root.rows : 0

                        delegate: StyledText {
                            id: weekText

                            Accessible.name: `Week ${weekText.text}`
                            Accessible.ignored: pane.modelData !== 0

                            required property int index

                            x: 0
                            y: weekText.index * root.cell
                            width: root.gutter
                            height: root.cell
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            text: `${TimeFormat.weekNumber(new Date(pane.first.getFullYear(), pane.first.getMonth(), 1 - pane.lead + weekText.index * root.columns))}`
                            font.pixelSize: Appearance.font.size.small
                            color: Appearance.colour.textFaint
                        }
                    }

                    Repeater {
                        model: root.columns * root.rows

                        delegate: StyledText {
                            id: cellText

                            Accessible.role: Accessible.Cell
                            Accessible.name: TimeFormat.dateText(cellText.day, "headline")
                            Accessible.ignored: pane.modelData !== 0
                            Accessible.selectable: true
                            Accessible.selected: cellText.isToday
                            Accessible.onPressAction: if (cellText.enabled)
                                root.turnTo(cellText.day)

                            required property int index

                            readonly property date day: new Date(pane.first.getFullYear(), pane.first.getMonth(), 1 - pane.lead + cellText.index)
                            readonly property bool inMonth: cellText.day.getMonth() === pane.first.getMonth()
                            readonly property bool isToday: cellText.index === pane.todayIndex

                            readonly property var usage: cellText.inMonth ? Usage.forDay(cellText.day) : null

                            readonly property real awake: cellText.usage ? Math.min(1, cellText.usage.minutes / (Config.values.usage.capHours * 60)) : 0

                            readonly property int level: cellText.awake > 0 ? Math.min(root.usageTones.length, Math.ceil(cellText.awake * root.usageTones.length)) : 0

                            x: root.gutter + (cellText.index % root.columns) * root.cell
                            y: Math.floor(cellText.index / root.columns) * root.cell
                            width: root.cell
                            height: root.cell
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter

                            text: `${cellText.day.getDate()}`
                            font.pixelSize: Appearance.font.size.normal

                            color: cellText.isToday ? Appearance.blend(Appearance.colour.text, Appearance.colour.onChosen, pane.glow) : cellText.inMonth ? Appearance.colour.text : Appearance.colour.textFaint

                            Loader {
                                id: tile

                                z: -1
                                active: cellText.isToday || cellText.level > 0
                                x: (root.cell - tile.width) / 2
                                y: (root.cell - tile.height) / 2
                                width: root.cell - Appearance.padding.small
                                height: tile.width

                                sourceComponent: SquircleRect {
                                    radius: Appearance.rounding.normal
                                    color: cellText.isToday ? Appearance.colour.chosen : root.usageTones[cellText.level - 1]

                                    opacity: cellText.isToday ? pane.glow : 1
                                }
                            }
                        }
                    }
                }
            }
        }

        Follow {
            id: settle

            speed: Appearance.animation.revealSpeed
            target: 0

            onValueChanged: if (!pager.paging)
                root.slide = settle.value
        }
    }
}
