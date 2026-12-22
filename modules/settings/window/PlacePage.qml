pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.modules.settings

Flickable {
    id: root

    required property var place
    property real column: root.width

    readonly property var sections: root.place ? root.place.sections.filter(s => !s.needs || s.needs(SettingsState)) : []
    readonly property bool single: root.sections.length === 1

    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Binding {
        target: SettingsView
        property: "tiny"
        value: root.column < 520
    }

    Binding {
        target: SettingsView
        property: "compact"
        value: root.column < 640
    }

    WheelStep {
        id: wheel

        flick: root
    }

    Connections {
        target: SettingsView

        function onFlashChanged(): void {
            seek.tries = 0;
            seek.restart();
        }
    }

    Component.onCompleted: seek.restart()

    Timer {
        id: seek

        property int tries: 0

        interval: 60
        onTriggered: {
            const uid = SettingsView.flash?.uid ?? "";
            if (!uid || Date.now() - SettingsView.flash.at > 1500)
                return;
            const cell = root.cellFor(body, uid);
            if (cell) {
                const y = cell.mapToItem(body, 0, 0).y;
                if (y < root.contentY || y + cell.height > root.contentY + root.height)
                    wheel.scrollTo(y - root.height / 3);
            } else if (++seek.tries < 8)
                seek.restart();
        }
    }

    function cellFor(item: Item, uid: string): Item {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i];
            if (child.row?.uid === uid && child.height > 0)
                return child;
            const inner = root.cellFor(child, uid);
            if (inner)
                return inner;
        }
        return null;
    }

    Column {
        id: body

        x: (root.width - width) / 2
        width: root.column
        bottomPadding: Appearance.padding.large

        Item {
            width: parent.width
            height: SettingsLook.plate + SettingsLook.pad

            SettingsPlate {
                id: plate

                icon: root.place?.icon ?? ""
            }

            StyledText {
                Accessible.role: Accessible.Heading
                Accessible.name: text
                x: plate.width + Appearance.padding.normal
                anchors.verticalCenter: plate.verticalCenter
                text: root.place?.name ?? ""
                font.pixelSize: Appearance.font.size.large
                font.weight: Font.Bold
            }
        }

        SettingsRows {
            width: parent.width
            rows: root.place?.rows ?? []
        }

        Item {
            width: 1
            height: root.sections.length ? Appearance.padding.small : 0
        }

        Repeater {
            model: root.sections

            delegate: PlaceSection {
                required property var modelData

                width: body.width
                section: modelData
                place: root.place.id
                title: root.single ? "" : modelData.title
            }
        }
    }
}
