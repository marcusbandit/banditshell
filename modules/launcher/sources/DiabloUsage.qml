pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import "../../../services/diablo.js" as Logic

FocusScope {
    id: root

    readonly property real pad: Appearance.padding.large
    readonly property bool narrow: panel.width < Appearance.sizes.launcherWidth * 1.05
    readonly property var choice: Diablo.usageChoice
    readonly property var everyone: Diablo.usage?.services ?? []
    readonly property var view: Logic.usageView(Diablo.usage, root.choice.hidden, root.choice.metric)
    readonly property bool limits: root.choice.metric === "limits"
    readonly property var metrics: ["cost", "tokens", "limits"]
    readonly property var spans: [1, 7, 30, 90]

    signal closed

    focus: true
    Component.onCompleted: root.forceActiveFocus()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (picker.visible)
                picker.visible = false;
            else
                root.closed();
        }
        event.accepted = true;
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colour.scrim

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.closed()
            onWheel: wheel => wheel.accepted = true
        }
    }

    SquircleRect {
        id: panel

        Accessible.role: Accessible.Dialog
        Accessible.name: "Usage"

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.pad
        width: Math.min(parent.width - root.pad * 2, Math.round(Appearance.sizes.launcherWidth * 1.6))
        height: Math.min(parent.height - root.pad * 2, rule.y + scroller.contentHeight + Appearance.padding.small)
        radius: Appearance.rounding.large
        color: Appearance.colour.surfaceSolid
        stroke: Appearance.colour.separator
        strokeWidth: Appearance.stroke.line

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            hoverEnabled: true
            onClicked: picker.visible = false
        }

        Item {
            id: header

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            height: root.narrow ? title.height + Appearance.padding.normal + controls.height : Math.max(title.height, controls.height)

            Row {
                id: title

                y: root.narrow ? 0 : Math.round((parent.height - height) / 2)
                height: shut.height
                spacing: Appearance.padding.normal

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Usage"
                    font.family: Diablo.family
                    font.pixelSize: Diablo.readSize
                    font.weight: Font.DemiBold
                }

                Button {
                    id: filter

                    anchors.verticalCenter: parent.verticalCenter
                    size: 0
                    icon: "filter_list"
                    text: Logic.filterLabel(root.everyone, root.choice.hidden)
                    family: Diablo.family
                    onClicked: picker.visible = !picker.visible
                }
            }

            Row {
                id: controls

                anchors.right: root.narrow ? undefined : shut.left
                anchors.rightMargin: Appearance.padding.normal
                y: root.narrow ? title.height + Appearance.padding.normal : Math.round((parent.height - height) / 2)
                spacing: Appearance.padding.normal

                Segments {
                    Accessible.name: "Period"

                    visible: !root.limits
                    fit: true
                    family: Diablo.family
                    options: ["Today", "7 days", "30 days", "90 days"]
                    current: root.spans.indexOf(root.choice.days)
                    onPicked: index => Diablo.chooseUsage({
                            days: root.spans[index]
                        })
                }

                Segments {
                    Accessible.name: "Show"

                    fit: true
                    family: Diablo.family
                    options: ["Cost", "Tokens", "Limits"]
                    current: root.metrics.indexOf(root.choice.metric)
                    onPicked: index => Diablo.chooseUsage({
                            metric: root.metrics[index]
                        })
                }
            }

            Button {
                id: shut

                Accessible.name: "Close"

                anchors.right: parent.right
                y: root.narrow ? 0 : Math.round((parent.height - height) / 2)
                style: "bare"
                size: 0
                icon: "close"
                onClicked: root.closed()
            }
        }

        Rectangle {
            id: rule

            y: header.y + header.height + root.pad
            width: parent.width
            height: Appearance.stroke.line
            color: Appearance.colour.separator
        }

        Flickable {
            id: scroller

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: rule.bottom
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Appearance.padding.small
            contentHeight: body.height + root.pad * 2
            boundsBehavior: Flickable.StopAtBounds
            acceptedButtons: Qt.NoButton
            clip: true

            WheelStep {
                flick: scroller
            }

            Loader {
                id: body

                x: root.pad
                y: root.pad
                width: scroller.width - root.pad * 2
                opacity: Diablo.usageStale && !root.limits ? 0.5 : 1
                sourceComponent: !Diablo.usage ? waiting : root.limits ? limitsPage : overviewPage
            }
        }

        ScrollBar {
            anchors.right: parent.right
            anchors.rightMargin: Appearance.padding.hair
            anchors.top: scroller.top
            anchors.bottom: scroller.bottom
            flick: scroller
        }

        Component {
            id: waiting

            Item {
                implicitHeight: Diablo.totalSize * 2

                DiabloDots {
                    anchors.centerIn: parent
                    running: Diablo.online
                    dot: 7
                    colour: Appearance.colour.textDim
                }
            }
        }

        Component {
            id: limitsPage

            DiabloLimits {
                services: root.view.limited
                at: Diablo.usage?.at ?? 0
                narrow: root.narrow
            }
        }

        Component {
            id: overviewPage

            DiabloSpend {
                view: root.view
                metric: root.choice.metric
                narrow: root.narrow
            }
        }

        SquircleRect {
            id: picker

            visible: false
            x: header.x + filter.x
            y: header.y + title.y + title.height + Appearance.padding.small
            z: 5
            width: choices.width + Appearance.padding.small * 2
            height: choices.height + Appearance.padding.small * 2
            radius: Appearance.rounding.normal
            color: Appearance.blend(Appearance.colour.surfaceSolid, Appearance.colour.text, 0.08)
            stroke: Appearance.colour.separator
            strokeWidth: Appearance.stroke.line

            MouseArea {
                Accessible.ignored: true

                anchors.fill: parent
            }

            Column {
                id: choices

                x: Appearance.padding.small
                y: Appearance.padding.small
                width: Math.round(Appearance.sizes.launcherWidth * 0.3)

                Choice {
                    name: "All services"
                    checked: !root.everyone.some(s => root.choice.hidden.indexOf(s.id) >= 0)
                    onPicked: Diablo.chooseUsage({
                        hidden: checked ? root.everyone.map(s => s.id) : []
                    })
                }

                Repeater {
                    model: root.everyone

                    delegate: Choice {
                        required property var modelData

                        name: modelData.name
                        tint: Diablo.tintOf(modelData.id)
                        checked: root.choice.hidden.indexOf(modelData.id) < 0
                        onPicked: Diablo.chooseUsage({
                            hidden: Logic.toggled(root.choice.hidden, modelData.id)
                        })
                    }
                }
            }
        }
    }

    component Choice: SquircleRect {
        id: option

        Accessible.role: Accessible.CheckBox
        Accessible.name: option.name
        Accessible.checkable: true
        Accessible.checked: option.checked
        Accessible.onPressAction: option.picked()
        Accessible.onToggleAction: option.picked()

        property string name: ""
        property bool checked: false
        property color tint: "transparent"

        signal picked

        width: choices.width
        height: Appearance.sizes.rowHeight
        radius: Appearance.rounding.small
        color: over.containsMouse ? Appearance.colour.fill : "transparent"

        Icon {
            id: tick

            x: Appearance.padding.small
            anchors.verticalCenter: parent.verticalCenter
            name: option.checked ? "check_box" : "check_box_outline_blank"
            size: Appearance.icon.small
            color: option.checked ? Appearance.colour.text : Appearance.colour.textDim
        }

        SquircleRect {
            id: dot

            visible: option.tint.a > 0
            x: tick.x + tick.width + Appearance.padding.normal
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            pill: "object"
            color: option.tint
        }

        StyledText {
            Accessible.ignored: true

            x: dot.visible ? dot.x + dot.width + Appearance.padding.small : dot.x
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - Appearance.padding.small
            elide: Text.ElideRight
            text: option.name
            font.family: Diablo.family
        }

        MouseArea {
            id: over

            Accessible.ignored: true

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: option.picked()
        }
    }
}
