import QtQuick
import qs.services
import "../../../services/diablo.js" as Logic

QtObject {
    id: root

    required property var search

    readonly property var said: Diablo.ready ? Logic.messageOf(root.search.text) : null

    readonly property bool intent: root.said !== null

    readonly property var kinds: ["diablo"]

    readonly property bool opening: root.search.presents && Diablo.ready && /^\s*>\s/.test(root.search.query)

    onOpeningChanged: if (root.opening && !root.search.presenting)
        Qt.callLater(root.openPage)

    readonly property Component page: Component {
        DiabloPage {}
    }

    readonly property var prefixes: !Diablo.ready ? [] : [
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
            items: root.said === null ? [] : [
                {
                    key: "diablo:message",
                    kind: "diablo",
                    text: root.said,
                    label: root.said || "Chat with Diablo",
                    detail: root.said ? "Diablo" : "",
                    iconSource: Diablo.face,
                    icon: "forum",
                    score: Infinity
                }
            ]
        }
    ]

    readonly property var commands: [
        {
            id: "diablochat",
            icon: "forum",
            label: "Chat with Diablo",
            words: "diablo chat message talk ask",
            hidden: !Diablo.ready,
            stay: true,
            run: () => root.openPage()
        },
        {
            id: "diablowindow",
            icon: "open_in_new",
            label: "Open Diablo in a window",
            words: "diablo chat window detach pop out",
            hidden: !Diablo.ready,
            run: () => Diablo.showWindow()
        }
    ]

    function openPage(): void {
        if (!root.search.presents || root.search.presenting)
            return;
        const typed = Logic.messageOf(root.search.query) ?? "";
        if (typed)
            Diablo.draft = Diablo.windowOpen && Diablo.draft.trim() ? `${Diablo.draft.replace(/\s+$/, "")}\n${typed}` : typed;
        if (Diablo.windowOpen) {
            root.search.leave(() => Diablo.showWindow());
            return;
        }
        root.search.present({
            component: root.page,
            name: "diablo",
            text: "Diablo",
            source: root
        });
    }

    function activate(row: var): void {
        root.openPage();
    }

    function actionsFor(row: var): var {
        return [
            {
                icon: "send",
                label: "Open chat",
                run: () => root.activate(row)
            }
        ];
    }
}
