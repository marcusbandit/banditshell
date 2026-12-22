import QtQuick

PlaceSection {
    id: root

    required property var home
    required property string named

    section: root.home.sections.find(s => s.title === root.named)
    place: root.home.id
    title: root.named
}
