import QtQuick
import qs.services
import "../../../services/diablo.js" as Logic

Image {
    id: root

    property real size: 32
    property string mood: ""
    property bool missing: false

    onMoodChanged: root.missing = false

    width: root.size
    height: root.size
    source: root.mood && !root.missing ? Logic.moodUrl(Diablo.hub.url, root.mood) : Diablo.face
    sourceSize.width: root.size * 2
    sourceSize.height: root.size * 2
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true

    onStatusChanged: if (root.status === Image.Error && root.mood)
        root.missing = true
}
