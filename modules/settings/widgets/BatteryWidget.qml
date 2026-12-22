import QtQuick
import "../window/pages/power"

Column {
    width: parent ? parent.width : 0

    BatteryGauge {
        width: parent.width
    }
}
