pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

Column {
    id: root

    property var block: ({})
    property bool detached: false
    property real textSize: Appearance.font.size.normal
    property color worn: Appearance.colour.text

    signal viewed

    readonly property string kind: String(root.block?.kind ?? "")
    readonly property string picture: root.kind === "image" ? (root.block.file ? (Diablo.stored[root.block.file] ?? "") : "") : ""
    readonly property string pictureUrl: root.picture ? `file://${root.picture}` : root.kind === "image" ? String(root.block.url ?? "") : ""
    readonly property var picked: root.kind === "question" ? Diablo.picks[root.block.id] : undefined
    readonly property bool open: root.kind === "question" && (!root.block.state || root.block.state === "pending") && root.picked === undefined
    readonly property string settled: {
        if (root.kind !== "question" || root.open)
            return "";
        const labels = root.block.answer?.labels ?? (root.block.answer?.choices ?? []).map(i => root.block.options?.[i]?.label).filter(Boolean);
        const chosen = root.picked !== undefined ? [root.block.options?.[root.picked]?.label ?? ""] : labels;
        return chosen.filter(Boolean).join(", ");
    }

    spacing: Appearance.padding.small

    Component.onCompleted: if (root.kind === "image" && root.block.file)
        Diablo.want(String(root.block.file))

    Item {
        Accessible.role: Accessible.Button
        Accessible.name: String(root.block?.caption ?? "") || "Picture"
        Accessible.onPressAction: if (root.pictureUrl !== "")
            root.viewed()

        visible: root.kind === "image" && root.pictureUrl !== ""
        width: root.width
        height: visible ? Math.round(root.width * (shot.aspect > 0 ? 1 / Math.max(0.4, shot.aspect) : 0.75)) : 0

        SquircleImage {
            id: shot

            anchors.fill: parent
            source: root.pictureUrl
            fillMode: Image.PreserveAspectFit
            radius: Appearance.rounding.normal
        }

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.viewed()
        }
    }

    StyledText {
        width: root.width
        visible: text !== ""
        text: root.kind === "image" ? String(root.block.caption ?? "") : root.kind === "notice" ? String(root.block.title ?? "") : root.kind === "question" ? String(root.block.question ?? "") : ""
        wrapMode: Text.Wrap
        font.family: Diablo.family
        font.pixelSize: root.kind === "question" ? root.textSize : Appearance.font.size.small
        color: root.kind === "question" ? Appearance.colour.text : Appearance.colour.textDim
    }

    StyledText {
        width: root.width
        visible: root.kind === "notice" && text !== ""
        text: root.kind === "notice" ? String(root.block.text ?? "") : ""
        wrapMode: Text.Wrap
        font.family: Diablo.family
        font.pixelSize: root.textSize
        color: root.block?.tone === "fail" ? Appearance.colour.alarm : Appearance.colour.textDim
    }

    Flow {
        width: root.width
        visible: root.kind === "actions" || root.open
        spacing: Appearance.padding.small

        Repeater {
            model: root.kind === "actions" ? (root.block.items ?? []) : root.open ? (root.block.options ?? []) : []

            delegate: Button {
                id: chip

                required property var modelData
                required property int index

                text: String(chip.modelData.label ?? "")
                size: 0
                family: Diablo.family
                paint: Qt.alpha(root.worn, root.kind === "question" && chip.index === root.block.recommended ? 0.3 : 0.16)
                onClicked: {
                    if (root.kind === "question")
                        Diablo.answer(String(root.block.id), chip.index, root.detached);
                    else if (chip.modelData.act && typeof chip.modelData.act === "object")
                        Diablo.act(chip.modelData.act);
                    else if (chip.modelData.say && chip.modelData.send !== false)
                        Diablo.say(String(chip.modelData.say), root.detached);
                }
            }
        }
    }

    StyledText {
        width: root.width
        visible: root.settled !== ""
        text: root.settled
        wrapMode: Text.Wrap
        font.family: Diablo.family
        font.pixelSize: Appearance.font.size.small
        color: Appearance.blend(Appearance.colour.textDim, root.worn, 0.5)
    }
}
