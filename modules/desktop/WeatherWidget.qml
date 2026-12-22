pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../services/weather.js" as Forecast
import "weather-facts.js" as Facts

DeskWidget {
    id: root

    readonly property real pad: Appearance.padding.card
    readonly property bool mirrored: root.chosen.align === "right"
    readonly property bool rangeShown: root.chosen.range && root.range !== ""
    readonly property var days: Weather.forecastReady ? Forecast.upcoming(Weather.forecast, clock.date.getTime()) : []
    readonly property var today: root.days.length > 0 && Forecast.isToday(root.days[0], clock.date.getTime()) ? root.days[0] : null
    readonly property var facts: Facts.facts(Weather.current, Weather.imperial)
    readonly property var hourDates: Facts.hourlyDates(Weather.wttrData)
    readonly property string dayShown: root.hourDates.indexOf(root.shownDay) >= 0 ? root.shownDay : ""
    readonly property var slots: root.dayShown !== "" ? Facts.dayHours(Weather.wttrData, root.dayShown, Weather.imperial) : Facts.hours(Weather.wttrData, clock.date.getTime(), Weather.imperial, 8)
    readonly property var sun: root.today ? Facts.sun(Weather.wttrData, root.today.date) : null
    readonly property var span: Forecast.weekRange(root.days.slice(0, 7))
    readonly property string range: root.today ? `H ${root.today.high}°  L ${root.today.low}°` : ""
    readonly property string placeLabel: Weather.location !== "" && Weather.fetchedFor !== Weather.location ? Forecast.placeName(Weather.location) : Weather.place

    property string shownDay: ""
    property bool searching: false
    property string query: ""
    property int choice: -1

    readonly property bool asking: root.searching && Forecast.placeName(root.query).length >= 3
    readonly property var matches: root.asking ? Weather.places : []
    readonly property bool fresh: Weather.placesFor === root.query && !Weather.findingPlaces
    readonly property string note: !(root.asking && root.fresh) || root.matches.length ? "" : Weather.placesFailed ? "Place suggestions need a connection" : "No town by that name"
    readonly property var entries: [
        {
            auto: true,
            name: "Use my connection's location",
            detail: "",
            text: ""
        }
    ].concat(root.matches.map(m => ({
                auto: false,
                name: m.name,
                detail: m.text.slice(m.name.length).replace(/^,\s*/, ""),
                text: m.text
            })))
    readonly property int lit: root.choice >= 0 && root.choice < root.entries.length ? root.choice : root.matches.length && root.fresh ? 1 : root.query.trim() === "" ? 0 : -1

    function sunText(minutes: real): string {
        return TimeFormat.clock(Math.floor(minutes / 60), minutes % 60);
    }

    function openSearch(): void {
        root.query = "";
        root.choice = -1;
        root.searching = true;
        root.wantsKeys = true;
    }

    function closeSearch(): void {
        root.searching = false;
        root.wantsKeys = false;
        root.query = "";
        if (Weather.placeQuery !== "")
            Weather.stopLooking();
    }

    function choose(index: int): void {
        const entry = root.entries[index];
        if (!entry || !entry.auto && !root.fresh)
            return;
        Weather.usePlace(entry.text);
        root.shownDay = "";
        root.closeSearch();
    }

    function step(by: int): void {
        const count = root.entries.length;
        const from = root.lit < 0 ? (by > 0 ? -1 : count) : root.lit;
        root.choice = (from + by + count) % count;
    }

    function pickDay(date: string, first: bool): void {
        root.shownDay = first || root.shownDay === date ? "" : date;
    }

    onQueryChanged: {
        root.choice = -1;
        if (root.searching && Forecast.placeName(root.query).length >= 3)
            Weather.lookUp(root.query);
        else if (Weather.placeQuery !== "")
            Weather.stopLooking();
    }
    onClosing: if (root.searching)
        root.closeSearch()
    onExpandedChanged: if (!root.expanded) {
        if (root.searching)
            root.closeSearch();
        root.shownDay = "";
    }

    key: "weather"

    function inspectData(): var {
        return {
            ready: Weather.ready,
            place: root.placeLabel,
            location: Weather.location,
            fetchedFor: Weather.fetchedFor,
            imperial: Weather.imperial,
            current: Weather.current,
            today: root.today,
            range: root.range,
            facts: root.facts,
            sun: root.sun,
            shownDay: root.shownDay,
            days: root.days,
            slots: root.slots
        };
    }
    fallbackSize: "medium"
    clearByDefault: true
    options: [
        {
            kind: "choice",
            key: "align",
            label: "Alignment",
            value: "left",
            choices: [
                {
                    value: "left",
                    label: "Left"
                },
                {
                    value: "right",
                    label: "Right"
                }
            ]
        },
        {
            kind: "toggle",
            key: "place",
            label: "Place name",
            value: true
        },
        {
            kind: "toggle",
            key: "details",
            label: "Feels like, wind, humidity",
            value: true
        },
        {
            kind: "toggle",
            key: "range",
            label: "High and low",
            value: true
        }
    ]

    WallClock {
        id: clock

        precision: WallClock.Minutes
    }

    small: Item {
        implicitWidth: smallRow.implicitWidth + root.pad * 2
        implicitHeight: smallRow.implicitHeight + Appearance.padding.normal * 2

        Row {
            id: smallRow

            x: root.pad
            y: Appearance.padding.normal
            spacing: Appearance.padding.normal
            layoutDirection: root.mirrored ? Qt.RightToLeft : Qt.LeftToRight

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: Weather.icon
                size: Math.round(Appearance.font.iconSize * 1.6)
                fill: 1
                color: Appearance.colour.text
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.temperature
                font.family: Appearance.font.lock
                font.pixelSize: Appearance.font.size.large
                font.weight: Font.DemiBold
            }
        }
    }

    strip: Item {
        implicitWidth: root.cellsWide(root.defaultCells)
        implicitHeight: root.cellsTall(4)

        Icon {
            id: stripIcon

            x: root.mirrored ? parent.width - root.pad - width : root.pad
            anchors.verticalCenter: parent.verticalCenter
            name: Weather.icon
            size: Math.round(Appearance.font.iconSize * 2)
            fill: 1
            color: Appearance.colour.text
        }

        StyledText {
            id: stripTemp

            x: root.mirrored ? stripIcon.x - Appearance.padding.normal - width : stripIcon.x + stripIcon.width + Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            text: Weather.temperature
            font.family: Appearance.font.lock
            font.pixelSize: Appearance.font.size.display
            font.weight: Font.DemiBold
        }

        Column {
            x: root.mirrored ? root.pad : stripTemp.x + stripTemp.width + Appearance.padding.large
            width: root.mirrored ? stripTemp.x - Appearance.padding.large - root.pad : parent.width - x - root.pad
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                width: parent.width
                text: Weather.summary.trim()
                horizontalAlignment: root.mirrored ? Text.AlignRight : Text.AlignLeft
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                visible: root.rangeShown
                text: root.range
                horizontalAlignment: root.mirrored ? Text.AlignRight : Text.AlignLeft
                color: Appearance.colour.textDim
                elide: Text.ElideRight
            }
        }
    }

    medium: Item {
        implicitWidth: root.restWide(Math.round(Appearance.font.size.small * 22) + root.pad * 2)
        implicitHeight: now.implicitHeight + root.pad * 2

        Now {
            id: now

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            mirrored: root.mirrored
            place: root.chosen.place
            details: root.chosen.details
            range: root.chosen.range
        }
    }

    large: Item {
        id: largeFace

        implicitWidth: Math.round(Appearance.font.size.small * 28) + root.pad * 2
        implicitHeight: Math.max(body.implicitHeight, finder.implicitHeight) + root.pad * 2

        Follow {
            id: seek

            target: root.searching ? 1 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
            startsAtTarget: true
        }

        Connections {
            target: root

            function onSearchingChanged(): void {
                if (!root.searching)
                    return;
                field.text = "";
                field.input.forceActiveFocus();
            }
        }

        Column {
            id: body

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.large
            opacity: 1 - seek.value
            visible: body.opacity > 0.002
            enabled: !root.searching

            Now {
                width: parent.width
                full: true
            }

            Row {
                id: hourly

                readonly property real cell: root.slots.length > 0 ? Math.floor(width / root.slots.length) : 0

                width: parent.width
                visible: root.slots.length > 0

                Repeater {
                    model: root.slots

                    delegate: Column {
                        id: slot

                        required property var modelData

                        Accessible.role: Accessible.ListItem
                        Accessible.name: `${slotHour.text} ${slot.modelData.temp}°${slot.modelData.rain >= 20 ? ` ${slot.modelData.rain}% rain` : ""}`

                        width: hourly.cell
                        spacing: Appearance.padding.hair

                        StyledText {
                            id: slotHour

                            Accessible.ignored: true
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: TimeFormat.clock(slot.modelData.hour, 0).replace(/:00/, "")
                            color: Appearance.colour.textFaint
                            font.pixelSize: Appearance.font.size.small
                        }

                        WeatherIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: Weather.iconFor(slot.modelData.code, slot.modelData.night)
                        }

                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: `${slot.modelData.temp}°`
                            Accessible.ignored: true
                            font.weight: Font.DemiBold
                        }

                        StyledText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: slot.modelData.rain >= 20 ? `${slot.modelData.rain}%` : " "
                            Accessible.ignored: true
                            color: Appearance.colour.textFaint
                            font.pixelSize: Appearance.font.size.small
                        }
                    }
                }
            }

            Column {
                width: parent.width
                visible: root.days.length > 1
                spacing: Appearance.padding.small

                Repeater {
                    model: root.days.slice(0, 7)

                    delegate: Item {
                        id: dayRow

                        required property var modelData
                        required property int index

                        readonly property var bar: Forecast.barOf(dayRow.modelData, root.span)
                        readonly property bool first: dayRow.index === 0 && !!root.today
                        readonly property bool hasHours: root.hourDates.indexOf(String(dayRow.modelData.date)) >= 0
                        readonly property bool shown: root.dayShown === String(dayRow.modelData.date)

                        Accessible.role: dayRow.hasHours ? Accessible.Button : Accessible.ListItem
                        Accessible.name: `${dayName.text} high ${dayRow.modelData.high}° low ${dayRow.modelData.low}°`
                        Accessible.selected: dayRow.shown
                        Accessible.onPressAction: if (dayRow.enabled && dayRow.hasHours)
                            root.pickDay(String(dayRow.modelData.date), dayRow.first)

                        width: parent.width
                        height: Math.max(dayName.implicitHeight, dayIcon.height)

                        SquircleRect {
                            x: -Appearance.padding.small
                            y: -Appearance.padding.hair
                            width: parent.width + Appearance.padding.small * 2
                            height: parent.height + Appearance.padding.hair * 2
                            radius: Appearance.rounding.small
                            color: dayRow.shown ? Appearance.colour.fillStrong : Appearance.colour.fill
                            visible: dayRow.shown || dayRow.hasHours && dayHover.hovered
                        }

                        StyledText {
                            id: dayName

                            Accessible.ignored: true

                            width: Math.round(Appearance.font.size.small * 4)
                            anchors.verticalCenter: parent.verticalCenter
                            text: dayRow.first ? "Today" : Qt.locale().dayName(Forecast.dateOf(dayRow.modelData.date).getDay(), Locale.ShortFormat)
                            color: dayRow.shown ? Appearance.colour.text : Appearance.colour.textDim
                        }

                        WeatherIcon {
                            id: dayIcon

                            x: dayName.width
                            anchors.verticalCenter: parent.verticalCenter
                            name: dayRow.modelData.icon
                        }

                        StyledText {
                            id: dayLow

                            Accessible.ignored: true

                            x: dayIcon.x + dayIcon.width + Appearance.padding.normal
                            width: Math.round(Appearance.font.size.small * 2.2)
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: `${dayRow.modelData.low}°`
                            color: Appearance.colour.textFaint
                        }

                        Item {
                            id: track

                            x: dayLow.x + dayLow.width + Appearance.padding.normal
                            width: dayHigh.x - x - Appearance.padding.normal
                            height: 4
                            anchors.verticalCenter: parent.verticalCenter

                            SquircleRect {
                                anchors.fill: parent
                                pill: "object"
                                color: Appearance.colour.fill
                            }

                            SquircleRect {
                                x: track.width * dayRow.bar.from
                                width: Math.max(track.height, track.width * (dayRow.bar.to - dayRow.bar.from))
                                height: track.height
                                pill: "object"
                                color: Appearance.colour.textDim
                            }
                        }

                        StyledText {
                            id: dayHigh

                            Accessible.ignored: true

                            anchors.right: parent.right
                            width: Math.round(Appearance.font.size.small * 2.2)
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            text: `${dayRow.modelData.high}°`
                            font.weight: Font.DemiBold
                        }

                        HoverHandler {
                            id: dayHover

                            enabled: dayRow.hasHours
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: dayRow.hasHours
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pickDay(String(dayRow.modelData.date), dayRow.first)
                        }
                    }
                }
            }
        }

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            enabled: root.searching
            onClicked: root.closeSearch()
        }

        Column {
            id: finder

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Appearance.padding.small
            opacity: seek.value
            visible: finder.opacity > 0.002
            enabled: root.searching

            Item {
                width: parent.width
                height: field.implicitHeight

                SearchField {
                    id: field

                    width: parent.width - shut.width - Appearance.padding.small
                    placeholder: "Search for a town"
                    clearable: false
                    onTextChanged: root.query = field.text
                    onAccepted: root.choose(root.lit)
                    Keys.onEscapePressed: root.closeSearch()
                    Keys.onUpPressed: root.step(-1)
                    Keys.onDownPressed: root.step(1)
                }

                Item {
                    id: shut

                    Accessible.role: Accessible.Button
                    Accessible.name: "Close"
                    Accessible.onPressAction: if (shut.enabled)
                        root.closeSearch()

                    x: parent.width - width
                    width: field.height
                    height: field.height

                    SquircleRect {
                        anchors.fill: parent
                        pill: "object"
                        color: Appearance.colour.fill
                        opacity: shutHover.hovered ? 1 : 0
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "close"
                        size: Appearance.icon.small
                        color: Appearance.colour.textDim
                    }

                    HoverHandler {
                        id: shutHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closeSearch()
                    }
                }
            }

            Item {
                width: parent.width
                height: Appearance.padding.hair
            }

            Repeater {
                model: root.entries

                delegate: Item {
                    id: entry

                    required property var modelData
                    required property int index

                    readonly property bool usable: entry.modelData.auto || root.fresh
                    readonly property bool current: entry.modelData.auto ? Weather.location === "" : entry.modelData.text === Weather.location

                    Accessible.role: Accessible.RadioButton
                    Accessible.name: entry.modelData.name
                    Accessible.description: entry.modelData.detail
                    Accessible.checkable: true
                    Accessible.checked: entry.current
                    Accessible.selected: entry.index === root.lit
                    Accessible.onPressAction: if (entry.enabled)
                        root.choose(entry.index)

                    width: finder.width
                    height: Appearance.font.line.normal + Appearance.font.line.small + Appearance.padding.small
                    opacity: entry.usable ? 1 : 0.5

                    SquircleRect {
                        anchors.fill: parent
                        radius: Appearance.rounding.small
                        color: entry.index === root.lit ? Appearance.colour.fillStrong : entryHover.hovered ? Appearance.colour.fill : "transparent"
                    }

                    Icon {
                        id: entryMark

                        x: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter
                        name: entry.modelData.auto ? "near_me" : "location_on"
                        size: Appearance.icon.small
                        fill: 1
                        color: Appearance.colour.textFaint
                    }

                    Column {
                        x: entryMark.x + entryMark.width + Appearance.padding.normal
                        width: (picked.visible ? picked.x - Appearance.padding.small : parent.width - Appearance.padding.normal) - x
                        anchors.verticalCenter: parent.verticalCenter

                        StyledText {
                            width: parent.width
                            text: entry.modelData.name
                            Accessible.ignored: true
                            elide: Text.ElideRight
                        }

                        StyledText {
                            width: parent.width
                            visible: entry.modelData.detail !== ""
                            text: entry.modelData.detail
                            Accessible.ignored: true
                            font.pixelSize: Appearance.font.size.small
                            color: Appearance.colour.textFaint
                            elide: Text.ElideRight
                        }
                    }

                    Icon {
                        id: picked

                        x: parent.width - width - Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.current
                        name: "check"
                        size: Appearance.icon.small
                        color: Appearance.colour.textDim
                    }

                    HoverHandler {
                        id: entryHover
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: entry.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.choose(entry.index)
                    }
                }
            }

            StyledText {
                x: Appearance.padding.normal
                visible: root.note !== ""
                text: root.note
                color: Appearance.colour.textFaint
            }
        }
    }

    component Now: Column {
        id: now

        property bool full: false
        property bool mirrored: false
        property bool place: true
        property bool details: true
        property bool range: true

        spacing: Appearance.padding.normal

        Item {
            id: placeLine

            width: parent.width
            height: Math.max(placeName.implicitHeight, sunRow.height)
            visible: now.full || now.place

            SquircleRect {
                x: placeRow.x - Appearance.padding.small
                y: -Appearance.padding.hair
                width: placeRow.width + Appearance.padding.small * 2
                height: placeLine.height + Appearance.padding.hair * 2
                radius: Appearance.rounding.small
                color: Appearance.colour.fill
                visible: now.full && placeTouch.containsMouse
            }

            Row {
                id: placeRow

                Accessible.role: now.full ? Accessible.Button : Accessible.StaticText
                Accessible.name: root.placeLabel
                Accessible.description: now.full ? "Search for a town" : ""
                Accessible.onPressAction: if (placeTouch.enabled)
                    root.openSearch()

                x: now.mirrored ? placeLine.width - width : 0
                height: parent.height
                spacing: Appearance.padding.hair

                Icon {
                    id: autoMark

                    anchors.verticalCenter: parent.verticalCenter
                    visible: Weather.location === ""
                    name: "near_me"
                    size: Appearance.icon.small
                    fill: 1
                    color: Appearance.colour.textFaint
                }

                StyledText {
                    id: placeName

                    Accessible.ignored: true

                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, placeLine.width - (sunRow.visible ? sunRow.width + Appearance.padding.large : 0) - (autoMark.visible ? autoMark.width + placeRow.spacing : 0) - (more.visible ? more.width + placeRow.spacing : 0))
                    text: root.placeLabel
                    color: Appearance.colour.textDim
                    elide: Text.ElideRight
                }

                Icon {
                    id: more

                    anchors.verticalCenter: parent.verticalCenter
                    visible: now.full
                    name: "expand_more"
                    size: Appearance.icon.small
                    color: Appearance.colour.textFaint
                }
            }

            Row {
                id: sunRow

                x: parent.width - width
                anchors.verticalCenter: parent.verticalCenter
                visible: now.full && !!root.sun
                spacing: Appearance.padding.normal

                Fact {
                    icon: "sunrise"
                    Accessible.name: `Sunrise ${text}`
                    sky: true
                    text: root.sun ? root.sunText(root.sun.rise) : ""
                }

                Fact {
                    icon: "sunset"
                    Accessible.name: `Sunset ${text}`
                    sky: true
                    text: root.sun ? root.sunText(root.sun.set) : ""
                }
            }

            MouseArea {
                id: placeTouch

                Accessible.ignored: true

                x: placeRow.x
                width: placeRow.width
                height: placeRow.height
                enabled: now.full
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openSearch()
            }
        }

        Item {
            width: parent.width
            height: Math.max(nowIcon.height, nowTemp.implicitHeight, nowWords.implicitHeight)

            WeatherIcon {
                id: nowIcon

                x: now.mirrored ? parent.width - width : 0
                anchors.verticalCenter: parent.verticalCenter
                name: Weather.icon
                size: Math.round(Appearance.font.iconSize * 2.6)
                tinted: now.full
            }

            StyledText {
                id: nowTemp

                x: now.mirrored ? nowIcon.x - Appearance.padding.normal - width : nowIcon.width + Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter
                text: Weather.temperature
                font.family: Appearance.font.lock
                font.pixelSize: Appearance.font.size.display
                font.weight: Font.DemiBold
            }

            Column {
                id: nowWords

                x: now.mirrored ? 0 : nowTemp.x + nowTemp.width + Appearance.padding.large
                width: now.mirrored ? nowTemp.x - Appearance.padding.large : parent.width - x
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: Weather.summary.trim()
                    horizontalAlignment: now.mirrored ? Text.AlignRight : Text.AlignLeft
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    visible: root.range !== "" && (now.full || now.range)
                    text: root.range
                    horizontalAlignment: now.mirrored ? Text.AlignRight : Text.AlignLeft
                    color: Appearance.colour.textDim
                    elide: Text.ElideRight
                }
            }
        }

        Flow {
            width: parent.width
            visible: !!root.facts && (now.full || now.details)
            spacing: Appearance.padding.large
            layoutDirection: now.mirrored ? Qt.RightToLeft : Qt.LeftToRight

            Fact {
                icon: "thermostat"
                text: root.facts?.feels ? `Feels ${root.facts.feels}` : ""
            }

            Fact {
                icon: "air"
                Accessible.name: `Wind ${text}`
                text: root.facts?.wind ?? ""
            }

            Fact {
                icon: "humidity_percentage"
                Accessible.name: `Humidity ${text}`
                text: root.facts?.humidity ?? ""
            }

        }
    }

    component Fact: Row {
        id: fact

        property string icon: ""
        property string text: ""
        property bool sky: false

        Accessible.role: Accessible.StaticText
        Accessible.name: fact.text

        visible: fact.text !== ""
        spacing: Appearance.padding.hair

        WeatherIcon {
            anchors.verticalCenter: parent.verticalCenter
            name: fact.icon
            size: fact.sky ? Appearance.icon.normal : Appearance.icon.small
            tinted: fact.sky
            fill: fact.sky ? 1 : 0
            colour: fact.sky ? Appearance.colour.textDim : Appearance.colour.textFaint
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: fact.text
            Accessible.ignored: true
            color: Appearance.colour.textDim
            font.pixelSize: Appearance.font.size.small
        }
    }
}
