import QtQuick
import Quickshell
import qs.config

Item {
    id: root

    Accessible.ignored: true

    property string path: ""
    property bool readOnly: false
    property string browseTip: "pick a folder"

    signal committed(string path)

    property bool editing: false
    readonly property bool typing: root.editing || root.path === "" && !root.readOnly

    implicitWidth: root.typing ? field.implicitWidth : shown.implicitWidth
    implicitHeight: Math.max(shown.implicitHeight, root.typing ? field.implicitHeight : 0)

    function expand(p: string): string {
        return p.startsWith("~") ? `${Quickshell.env("HOME")}${p.slice(1)}` : p;
    }

    SettingsPath {
        id: shown

        Accessible.name: root.Accessible.name

        anchors.verticalCenter: parent.verticalCenter
        visible: !root.typing
        path: root.path
        readOnly: root.readOnly
        browseTip: root.browseTip
        onOpened: Quickshell.execDetached(["xdg-open", root.expand(root.path)])
        onBrowsed: {
            root.editing = true;
            Qt.callLater(field.take);
        }
    }

    SettingsField {
        id: field

        Accessible.name: root.Accessible.name || "Path"

        anchors.verticalCenter: parent.verticalCenter
        visible: root.typing
        width: 260
        text: root.path
        onCommitted: t => {
            root.editing = false;
            if (t.trim() && t !== root.path)
                root.committed(t.trim());
        }
        onEditingChanged: if (!editing)
            root.editing = false
    }
}
