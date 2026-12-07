pragma ComponentBehavior: Bound

import QtQuick
import qs.services

DeskWidget {
    id: root

    readonly property var blankSize: DesktopLayout.blankSizeOf(root.key)
    readonly property int blankCols: root.blankSize.cols
    readonly property int blankRows: root.blankSize.rows

    isBlank: true
    editLabel: "Blank widget"
    fallbackSize: "medium"

    function inspectData(): var {
        return {
            blank: true,
            cols: root.blankCols,
            rows: root.blankRows
        };
    }

    medium: Component {
        Item {
            implicitWidth: root.cellsWide(root.blankCols)
            implicitHeight: root.cellsTall(root.blankRows)
        }
    }
}
