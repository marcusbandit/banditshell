import QtQuick
import Quickshell.Io
import qs.config
import "theme-file.js" as Themed

FileView {
    id: root

    property string named: Themes.activeName

    readonly property bool active: root.named === Themes.activeName
    readonly property var card: Themes.catalogue.find(t => t.name === root.named) ?? null
    property string words: ""
    readonly property var theme: root.active ? Appearance.chosenTheme : Themed.themeFrom(root.words, root.card, Themes.slate)

    path: `${Themes.themeRoot}/themes/${root.named}/colors.toml`
    watchChanges: true
    printErrors: false
    onPathChanged: root.words = ""
    onFileChanged: root.reload()
    onLoaded: root.words = root.text()
}
