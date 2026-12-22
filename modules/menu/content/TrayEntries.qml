pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.components
import "tray-menu.js" as TrayRows

Column {
    id: root

    property var menu: null

    property var opened: null

    readonly property var rows: TrayRows.tidy([...opener.children.values])
    readonly property int count: root.rows.shown.length

    property real branchWidth: 0

    readonly property real naturalWidth: {
        let widest = root.opened ? root.branchWidth : 0;
        for (let i = 0; i < repeater.count; i++)
            widest = Math.max(widest, repeater.itemAt(i)?.rowWidth ?? 0);
        return widest;
    }

    spacing: 0

    QsMenuOpener {
        id: opener

        menu: root.menu
    }

    function choose(entry: var): void {
        if (entry.hasChildren) {
            root.opened = root.opened === entry ? null : entry;
            return;
        }
        entry.triggered();
        root.QsWindow.window?.menus?.hide();
    }

    function markOf(entry: var): string {
        const on = entry?.checkState === Qt.Checked;
        switch (entry?.buttonType) {
        case QsMenuButtonType.CheckBox:
            return on ? "check_box" : "check_box_outline_blank";
        case QsMenuButtonType.RadioButton:
            return on ? "radio_button_checked" : "radio_button_unchecked";
        default:
            return "";
        }
    }

    Repeater {
        id: repeater

        model: ScriptModel {
            values: root.rows.shown
        }

        delegate: Column {
            id: entry

            required property var modelData
            required property int index

            readonly property bool branch: entry.modelData?.hasChildren ?? false
            readonly property bool showing: root.opened === entry.modelData
            readonly property bool first: entry.index === 0 || (root.rows.apart[entry.index] ?? false) || root.rows.shown[entry.index - 1] === root.opened
            readonly property bool last: entry.index === root.count - 1 || (root.rows.apart[entry.index + 1] ?? false)
            readonly property real rowWidth: row.naturalWidth

            width: root.width
            topPadding: entry.index === 0 ? 0 : root.rows.apart[entry.index] ? Appearance.padding.small : Appearance.stroke.line

            TrayRow {
                id: row

                width: entry.width
                label: entry.modelData?.text ?? ""
                icon: root.markOf(entry.modelData)
                iconSource: entry.modelData?.icon ?? ""
                checkable: row.icon !== ""
                checked: entry.modelData?.checkState === Qt.Checked
                interactive: entry.modelData?.enabled ?? false
                alarm: TrayRows.leaves(row.label)
                opens: entry.first
                closes: entry.last || entry.showing
                trailingIcon: entry.branch ? "expand_more" : ""
                trailingTurn: turn.value

                onActivated: root.choose(entry.modelData)

                Follow {
                    id: turn

                    target: entry.showing ? 180 : 0
                    speed: Appearance.animation.revealSpeed
                }
            }

            MenuLayer {
                width: entry.width
                open: entry.showing

                Item {
                    width: parent.width
                    height: branchLoader.height + Appearance.padding.small * 2

                    Loader {
                        id: branchLoader

                        property bool kept: false

                        y: Appearance.padding.small
                        width: parent.width
                        source: entry.showing || branchLoader.kept ? "TrayEntries.qml" : ""

                        onLoaded: {
                            branchLoader.kept = true;
                            item.menu = Qt.binding(() => entry.modelData);
                            item.width = Qt.binding(() => branchLoader.width);
                        }

                        Binding {
                            target: root
                            property: "branchWidth"
                            value: (branchLoader.item?.naturalWidth ?? 0) + Appearance.padding.large
                            when: entry.showing
                        }
                    }
                }
            }
        }
    }
}
