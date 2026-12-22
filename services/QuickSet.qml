pragma Singleton

import QtQuick
import Quickshell
import qs.config
import "quick-set.js" as Logic

Singleton {
    id: root

    property var missing: []

    readonly property var settings: Config.values.quick
    readonly property var shown: Logic.shown(root.settings.order, root.settings.hidden, root.missing)

    readonly property bool emptied: root.settings.hidden.length > 0 && Logic.present(root.settings.order, root.missing).every(key => root.settings.hidden.includes(key))

    function arrange(items: var): var {
        return Logic.arrange(items, root.settings.order, root.emptied ? [] : root.settings.hidden);
    }

    SharedService {
        name: "quickSet"
        owner: root
        keys: ["missing"]
    }
}
