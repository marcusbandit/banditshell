import QtQuick
import "cover.js" as Cover

Image {
    id: root

    property point focusPoint: Qt.point(0.5, 0.5)

    readonly property var place: Cover.placed(root.implicitWidth, root.implicitHeight, root.parent?.width ?? 0, root.parent?.height ?? 0, root.focusPoint, Screen.devicePixelRatio)

    x: root.place.x
    y: root.place.y
    width: root.place.width
    height: root.place.height
    fillMode: Image.PreserveAspectCrop
}
