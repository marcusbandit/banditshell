import QtQuick
import qs.services
import "../../../services/assistant.js" as Logic

QtObject {
    id: root

    required property var search

    readonly property var said: Assistant.diabloReady ? Logic.diabloOf(root.search.text) : null

    readonly property bool intent: root.said !== null

    readonly property var kinds: ["diablo"]

    readonly property bool answered: Assistant.target === "diablo" && !Assistant.error && Assistant.shownFor(root.search.text)

    readonly property var prefixes: !Assistant.diabloReady ? [] : [
            {
                section: "Ask and look up",
                word: ">",
                example: "> are you there",
                about: "Message Diablo",
                icon: "forum",
                also: []
            }
        ]

    readonly property var groups: [
        {
            key: "diablo",
            title: "Diablo",
            items: !root.said || root.answered ? [] : [
                {
                    key: "diablo:message",
                    kind: "diablo",
                    text: root.said,
                    label: root.said,
                    detail: Assistant.target === "diablo" && Assistant.following ? "Diablo · same chat" : "Diablo",
                    icon: "forum",
                    score: Infinity
                }
            ]
        }
    ]

    function activate(row: var): void {
        if (Assistant.streaming && Assistant.topic === root.search.text)
            return;
        Assistant.message(row.text, root.search.text);
    }

    function complete(row: var): bool {
        if (row?.kind !== "diablo")
            return false;
        root.activate(row);
        return true;
    }

    function actionsFor(row: var): var {
        return [
            {
                icon: "send",
                label: "Send",
                run: () => root.activate(row)
            }
        ];
    }
}
