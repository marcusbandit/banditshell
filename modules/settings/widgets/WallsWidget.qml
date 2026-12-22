pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import qs.modules.settings.window

Column {
    id: root

    property var row: ({})

    readonly property string screen: Settings.screenName
    readonly property string shown: Wallpaper.currentOn(root.screen)
    readonly property real aspect: Math.max(1, Math.min(3.6, Wallpaper.screenAspect(root.screen) || 16 / 9))
    readonly property int columns: Math.max(1, Math.round((root.width + root.gap) / (root.aspect > 2.2 ? 340 : 230)))
    readonly property real gap: SettingsLook.gap
    readonly property real tile: (root.width - (root.columns - 1) * root.gap) / root.columns
    readonly property int batch: root.columns * 12

    property string lead: ""
    property int room: Math.max(root.columns * 3, 4)

    readonly property var ordered: {
        const list = Wallpaper.available;
        const real = Wallpaper.screenAspect(root.screen);
        const first = list.includes(root.lead) ? [root.lead] : [];
        const rest = list.filter(p => p !== root.lead);
        return {
            fit: first.concat(rest).filter(p => Wallpaper.fits(p, real)),
            cut: first.concat(rest).filter(p => !Wallpaper.fits(p, real))
        };
    }
    readonly property var fit: root.ordered.fit.slice(0, root.room)
    readonly property var cut: root.ordered.cut.slice(0, Math.max(0, root.room - root.ordered.fit.length))
    readonly property int hidden: root.ordered.fit.length + root.ordered.cut.length - root.fit.length - root.cut.length

    width: parent ? parent.width : 0
    spacing: root.gap

    Component.onCompleted: root.lead = root.shown

    function pick(card: Item, path: string, x: real, y: real): void {
        const at = card.mapToItem(null, x, y);
        const w = card.Window.width || 1;
        const h = card.Window.height || 1;
        if (!SettingsState.v("wallOn"))
            SettingsState.set("wallOn", true);
        if (SettingsState.v("wallTarget") === "everywhere")
            Wallpaper.setFromAll(path, at.x / w, at.y / h);
        else
            Wallpaper.setFrom(root.screen, path, at.x / w, at.y / h);
    }

    component Shelf: Grid {
        id: shelf

        property var pictures: []

        columns: root.columns
        spacing: root.gap
        visible: shelf.pictures.length > 0

        Repeater {
            model: shelf.pictures

            delegate: PickCard {
                id: card

                required property string modelData

                readonly property string poster: Wallpaper.faceOf(card.modelData)

                Accessible.name: Wallpaper.nameOf(card.modelData)
                width: root.tile
                drawn: Math.round((width - inset * 2) / root.aspect)
                on: SettingsState.v("wallOn") && card.modelData === root.shown
                onPicked: (x, y) => root.pick(card, card.modelData, x, y)

                SquircleRect {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal - 4
                    color: Appearance.colour.fillStrong
                }

                SquircleImage {
                    anchors.fill: parent
                    radius: Appearance.rounding.normal - 4
                    source: card.poster
                    focusPoint: Wallpaper.focusOn(root.screen, card.modelData)
                }

                SquircleRect {
                    x: parent.width - width - 8
                    y: 8
                    width: 32
                    height: 32
                    visible: Wallpaper.movesOf(card.modelData)
                    pill: "object"
                    color: Qt.alpha(Appearance.colour.surfaceSolid, 0.8)

                    Icon {
                        anchors.centerIn: parent
                        name: SettingsState.v("wallAnim") ? "play_arrow" : "pause"
                        fill: 1
                        color: Appearance.colour.text
                    }
                }
            }
        }
    }

    component Heading: StyledText {
        Accessible.role: Accessible.Heading
        Accessible.name: text
        x: 20
        height: 40
        verticalAlignment: Text.AlignVCenter
        color: Appearance.colour.textDim
        visible: root.fit.length > 0 && root.cut.length > 0
    }

    Heading {
        text: "Fits this screen"
    }

    Shelf {
        pictures: root.fit
    }

    Heading {
        text: "Cropped at the edges"
    }

    Shelf {
        pictures: root.cut
    }

    SettingsButton {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.hidden > 0
        text: `Show ${Math.min(root.hidden, root.batch)} more`
        onClicked: root.room += root.batch
    }
}
