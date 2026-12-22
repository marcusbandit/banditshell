import QtQuick
import qs.config
import qs.modules.settings.window

PagePane {
    id: root

    readonly property real inner: root.width - root.pad * 2
    default property alias fields: stack.data

    Column {
        id: stack

        width: root.inner
        spacing: Appearance.padding.small
    }
}
