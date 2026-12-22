import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Item {
    id: root

    Accessible.role: Accessible.Button
    Accessible.name: root.name
    Accessible.description: root.status
    Accessible.onPressAction: root.clicked()

    property string name: ""
    property string icon: ""
    property string status: ""
    property var toggle: null
    property var slider: null
    property var options: []

    readonly property real pad: Appearance.padding.card
    readonly property real sliderRoom: root.slider ? bar.height + Appearance.padding.small : 0
    readonly property real optionRoom: root.options.length ? picks.height + Appearance.padding.small : 0

    signal clicked

    implicitHeight: root.pad * 2 + head.height + root.sliderRoom + root.optionRoom

    SquircleRect {
        anchors.fill: parent
        radius: Appearance.rounding.large
        color: Appearance.blend(Appearance.colour.tile, Appearance.colour.fillStrong, warm.value)

        Follow {
            id: warm

            target: press.containsMouse ? 0.7 : 0
            speed: Appearance.animation.revealSpeed
            epsilon: Appearance.animation.fadeEpsilon
        }
    }

    MouseArea {
        id: press

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Item {
        id: head

        x: root.pad
        y: root.pad
        width: root.width - root.pad * 2
        height: Math.max(words.implicitHeight, 32)

        Icon {
            id: glyph

            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            fill: 1
            size: Appearance.icon.large
        }

        Column {
            id: words

            x: glyph.width + Appearance.padding.normal
            width: parent.width - x - (flip.active ? flip.width + Appearance.padding.small : 0)

            StyledText {
                Accessible.ignored: true
                width: parent.width
                text: root.name
                font.weight: Font.Bold
                elide: Text.ElideRight
            }

            StyledText {
                Accessible.ignored: true
                width: parent.width
                text: root.status
                color: Appearance.colour.textDim
                elide: Text.ElideRight
                visible: text !== ""
            }
        }

        Loader {
            id: flip

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            active: !!root.toggle

            sourceComponent: Toggle {
                Accessible.name: root.name
                zoom: 1.15
                checked: !!root.toggle?.on
                onToggled: root.toggle.flip()
            }
        }
    }

    Loader {
        id: bar

        x: root.pad
        y: picks.active ? picks.y - height - Appearance.padding.small : root.height - root.pad - height
        width: root.width - root.pad * 2
        active: !!root.slider

        sourceComponent: SettingsTrack {
            Accessible.name: root.name
            value: root.slider?.value ?? 0
            from: root.slider?.from ?? 0
            to: root.slider?.to ?? 1
            step: root.slider?.step ?? 0.01
            onMoved: v => root.slider.move(v)
        }
    }

    Loader {
        id: picks

        x: root.pad
        y: root.height - root.pad - height
        width: root.width - root.pad * 2
        active: root.options.length > 0

        sourceComponent: SettingsSegments {
            Accessible.name: root.name
            segmentHeight: 40
            single: true
            options: root.options.map(o => o.name)
            current: root.options.findIndex(o => o.on)
            onPicked: i => root.options[i].pick()
        }
    }
}
