import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Column {
    id: root

    property var item: null

    readonly property real menuWidthHint: Math.max(head.naturalWidth, entries.naturalWidth)

    spacing: Appearance.padding.small

    TrayRow {
        id: head

        width: root.width
        heads: true
        interactive: !!root.item && !root.item.onlyMenu
        label: Tray.nameOf(root.item)
        detail: Tray.detailOf(root.item)
        trailingIcon: head.interactive ? "open_in_new" : ""

        mark: Component {
            AppMark {
                spec: Tray.markFor(root.item)
                fits: AppIcons.fits
                onMeasured: (path, box) => AppIcons.recordFit(path, box)
            }
        }

        onActivated: {
            Tray.activate(root.item);
            root.QsWindow.window?.menus?.hide();
        }
    }

    TrayEntries {
        id: entries

        width: root.width
        visible: entries.count > 0
        menu: root.item?.menu ?? null
    }

    StyledText {
        x: head.labelX
        visible: !entries.count && (root.item?.onlyMenu ?? false)
        text: "nothing here yet"
        color: Appearance.colour.textFaint
    }
}
