pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services

FocusScope {
    id: root

    Accessible.role: Accessible.Dialog
    Accessible.name: "Picture viewer"

    property var files: []
    property int index: 0
    property string place: ""
    property bool copied: false

    readonly property var file: root.files[root.index] ?? null
    readonly property string source: root.file ? Diablo.sourceOf(root.file) : ""
    readonly property bool lost: shot.status === Image.Error || !root.source && (!Diablo.online || !!Diablo.missing[root.file?.id ?? ""])
    readonly property bool several: root.files.length > 1
    readonly property real pad: Appearance.padding.large
    readonly property real side: root.several ? back.width + root.pad * 2 : root.pad

    signal closed

    function step(by: int): void {
        root.index = Math.max(0, Math.min(root.files.length - 1, root.index + by));
    }

    function copy(): void {
        Diablo.copy(path.selectedText || root.place);
        root.copied = true;
        forget.restart();
    }

    function find(): void {
        const file = root.file;
        root.place = "";
        root.copied = false;
        if (!file)
            return;
        Diablo.wantFile(file);
        Diablo.placeOf(file, place => {
            if (root.file === file)
                root.place = place;
        });
    }

    onFileChanged: root.find()
    Component.onCompleted: root.forceActiveFocus()

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape)
            root.closed();
        else if (event.key === Qt.Key_Left)
            root.step(-1);
        else if (event.key === Qt.Key_Right)
            root.step(1);
        else if (event.matches(StandardKey.Copy))
            root.copy();
        event.accepted = true;
    }

    Timer {
        id: forget

        interval: 1200
        onTriggered: root.copied = false
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.withAlpha(Appearance.colour.scrim, 0.9)

        MouseArea {
            Accessible.ignored: true

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.AllButtons
            onClicked: root.closed()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Item {
        id: frame

        x: root.side
        y: shut.y + shut.height + root.pad
        width: root.width - root.side * 2
        height: facts.y - root.pad - y

        SquircleImage {
            id: shot

            readonly property real naturalWidth: implicitSourceWidth / Screen.devicePixelRatio
            readonly property real naturalHeight: implicitSourceHeight / Screen.devicePixelRatio
            readonly property real fit: naturalWidth > 0 && naturalHeight > 0 ? Math.min(1, frame.width / naturalWidth, frame.height / naturalHeight) : 0

            anchors.centerIn: parent
            width: Math.round(naturalWidth * fit)
            height: Math.round(naturalHeight * fit)
            decodeWidth: frame.width
            decodeHeight: frame.height
            fillMode: Image.PreserveAspectFit
            source: root.source
            radius: Appearance.rounding.normal

            MouseArea {
                Accessible.ignored: true

                anchors.fill: parent
            }
        }

        DiabloDots {
            anchors.centerIn: parent
            visible: !shot.ready && !root.lost
            running: visible
            dot: 8
            colour: Appearance.colour.text
        }

        Icon {
            anchors.centerIn: parent
            visible: root.lost
            name: "broken_image"
            size: Appearance.icon.large
            color: Appearance.colour.textDim
        }
    }

    Button {
        id: shut

        Accessible.name: "Close"

        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.pad
        icon: "close"
        onClicked: root.closed()
    }

    Repeater {
        model: root.several ? [back, forth, facts] : [facts]

        delegate: MouseArea {
            Accessible.ignored: true

            required property Item modelData

            anchors.fill: modelData
        }
    }

    Button {
        id: back

        Accessible.name: "Previous picture"

        visible: root.several
        x: root.pad
        y: Math.round(frame.y + (frame.height - height) / 2)
        icon: "chevron_left"
        interactive: root.index > 0
        onClicked: root.step(-1)
    }

    Button {
        id: forth

        Accessible.name: "Next picture"

        visible: root.several
        x: root.width - width - root.pad
        y: back.y
        icon: "chevron_right"
        interactive: root.index < root.files.length - 1
        onClicked: root.step(1)
    }

    Column {
        id: facts

        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - height - root.pad
        width: Math.min(root.width - root.pad * 2, Appearance.sizes.launcherWidth * 1.4)
        spacing: Appearance.padding.small

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, facts.width)
            text: root.file ? `${root.file.name}${root.several ? `  ${root.index + 1}/${root.files.length}` : ""}` : ""
            elide: Text.ElideMiddle
            font.family: Diablo.family
            font.pixelSize: Appearance.font.size.normal
            color: Appearance.colour.text
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            height: Math.max(path.height, take.height)
            spacing: Appearance.padding.small

            TextEdit {
                id: path

                Accessible.role: Accessible.StaticText
                Accessible.name: root.place || "File path"
                Accessible.readOnly: true

                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(Math.ceil(measure.advanceWidth) + 2, facts.width - take.width - Appearance.padding.small)
                text: root.place
                textFormat: TextEdit.PlainText
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                font.family: Diablo.family
                font.pixelSize: Appearance.font.size.small
                renderType: Text.NativeRendering
                color: Appearance.colour.textDim
                selectionColor: Qt.alpha(Appearance.colour.accent, 0.4)
                selectedTextColor: Appearance.colour.text

                TextMetrics {
                    id: measure

                    font: path.font
                    text: path.text
                }
            }

            Button {
                id: take

                Accessible.name: root.copied ? "Copied" : "Copy path"

                anchors.verticalCenter: parent.verticalCenter
                visible: root.place !== ""
                style: "bare"
                size: 0
                icon: root.copied ? "check" : "content_copy"
                onClicked: root.copy()
            }
        }
    }
}
