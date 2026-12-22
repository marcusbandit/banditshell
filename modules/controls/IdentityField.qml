pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.components
import qs.services
import "certificate-files.js" as CertificateFiles

Item {
    id: root

    Accessible.role: Accessible.Pane
    Accessible.name: `Sign in to ${root.placeholder}`

    property string placeholder: ""

    property var methods: ["peap", "ttls", "tls"]
    property string refusal: ""
    property string domain: ""
    property string note: ""
    property bool noteIsTrouble: false
    property bool noteWarns: false
    property string suggestion: ""
    property string fill: ""
    property bool busy: false
    property bool checking: false
    property bool capsLock: false
    property var readServer: text => text.trim()
    property var schoolOf: (domain, identity) => null
    property var innerOf: method => []
    property var innerLabel: inner => inner.toUpperCase()
    property var outerOf: (method, identity) => ""

    signal accepted(var form, string password)
    signal check(var form)
    signal cancelled
    signal capsAsked

    property int method: 0
    property string trust: "auto"
    property bool more: false
    property var inner: ({})

    readonly property string methodName: root.methods[Math.min(root.method, root.methods.length - 1)] ?? ""
    readonly property bool tls: root.methodName === "tls"
    readonly property bool canCheck: root.methods.includes("peap")
    readonly property bool needsServer: !server.text.trim()
    readonly property bool looksUp: root.needsServer && root.canCheck && !root.tls
    readonly property var innerChoices: root.innerOf(root.methodName)
    readonly property string innerName: root.innerChoices.includes(root.inner[root.methodName]) ? root.inner[root.methodName] : root.innerChoices[0] ?? ""
    readonly property string outerDefault: root.outerOf(root.methodName, identity.text)
    readonly property bool filled: !!identity.text && (root.tls ? !!root.pathOf(certificate) : !!password.text)
    readonly property bool authorityMissing: root.trustKey === "file" && !root.pathOf(authority)
    readonly property bool keyMissing: root.tls && !root.pathOf(key) && CertificateFiles.needsKey(root.found, root.pathOf(certificate))
    readonly property bool started: (!!identity.text && identity.text !== root.autoIdentity) || !!password.text || (!!root.pathOf(certificate) && root.pathOf(certificate) !== root.autoCertificate)
    readonly property bool certificateMissing: root.tls && !root.pathOf(certificate)
    readonly property bool passwordMissing: !root.tls && !password.text && !root.looksUp
    readonly property bool keyPasswordMissing: root.keyLocked && !keyPassword.text
    readonly property string keyPath: !root.tls ? "" : root.keyCarried ? root.pathOf(certificate) : root.pathOf(key)
    readonly property bool keyKnown: root.found.some(f => f.path === root.keyPath)
    readonly property bool asksKeyPassword: !!root.keyPath && (root.keyLocked || !root.keyKnown)
    readonly property bool serverMissing: root.needsServer && !root.looksUp
    readonly property bool outerSpaced: !root.tls && /\s/.test(outer.text.trim())
    readonly property real now: Date.now()
    readonly property string authorityProblem: root.trustKey === "file" ? CertificateFiles.problem(root.found, root.pathOf(authority), "authority", root.now) : ""
    readonly property string certificateProblem: root.tls ? CertificateFiles.problem(root.found, root.pathOf(certificate), "client", root.now) : ""
    readonly property string keyProblem: root.tls && !root.keyCarried && !!root.pathOf(key) ? CertificateFiles.problem(root.found, root.pathOf(key), "key", root.now) : ""
    readonly property string fileProblem: root.authorityProblem || root.certificateProblem || root.keyProblem
    readonly property string authorityPrint: root.trustKey === "file" ? CertificateFiles.fingerprintAt(root.found, root.pathOf(authority)) : ""
    readonly property string printVerdict: root.authorityPrint ? CertificateFiles.compare(root.authorityPrint, published.text) : ""
    readonly property bool printDiffers: root.printVerdict === "differs"
    readonly property bool rootsUnrelated: root.trustKey === "file" && CertificateFiles.unrelated(root.found, root.readServer(server.text))
    readonly property bool blocked: root.authorityMissing || root.printDiffers || root.outerSpaced || !!root.fileProblem || (!root.looksUp && (!identity.text || root.certificateMissing || root.keyMissing || root.passwordMissing || root.serverMissing)) || chooser.running
    readonly property string blockReason: {
        if (!root.blocked)
            return "";
        if (chooser.running)
            return "the file picker is open.";
        if (root.authorityMissing)
            return "pick your school's root certificate, or set Trust back to system.";
        if (root.fileProblem)
            return root.fileProblem;
        if (root.printDiffers)
            return "the root certificate's fingerprint is not the one you pasted.";
        if (root.looksUp)
            return root.outerSpaced ? root.outerFix : "";
        if (!identity.text)
            return root.tls ? "fill in the name on your certificate." : "fill in your username.";
        if (root.certificateMissing)
            return "pick your certificate file.";
        if (root.keyMissing)
            return "pick the certificate's key file.";
        if (root.passwordMissing)
            return "fill in your password.";
        if (root.serverMissing)
            return "enter the server name.";
        return root.outerSpaced ? root.outerFix : "";
    }
    readonly property string outerFix: `take out the space in the anonymous identity, as in ${root.outerDefault.includes("@") ? root.outerDefault : "anonymous@school.edu"}.`
    readonly property bool moreNeeded: root.started && (root.authorityMissing || root.printDiffers || root.outerSpaced)
    property bool serverUp: false

    onNeedsServerChanged: if (root.needsServer && !server.input.activeFocus)
        root.serverUp = true

    Connections {
        target: server.input

        function onActiveFocusChanged(): void {
            if (!server.input.activeFocus && root.needsServer)
                root.serverUp = true;
        }
    }

    onMoreNeededChanged: if (root.moreNeeded)
        root.more = true

    readonly property bool serverChecked: !!root.readServer(server.text) && !root.authorityMissing
    readonly property bool plainInside: root.methodName === "ttls" && root.innerName === "pap"

    readonly property var school: server.text.trim() ? root.schoolOf(server.text, "") : root.schoolOf("", identity.text)
    readonly property var trustKeys: root.school ? ["school", "system", "file"] : ["system", "file"]
    readonly property var trustNames: root.school ? [root.school.school, "system", "a file"] : ["system", "a file"]
    readonly property string trustKey: root.trustKeys.includes(root.trust) ? root.trust : root.school ? "school" : "system"

    property var found: []
    readonly property var authorities: CertificateFiles.roots(root.found, root.readServer(server.text), Date.now(), 4)
    readonly property var clients: CertificateFiles.clients(root.found, Date.now(), 4)
    readonly property var keys: CertificateFiles.keys(root.found, 4)
    readonly property bool keyCarried: root.tls && CertificateFiles.carriesKey(root.found, root.pathOf(certificate))
    readonly property bool keyLocked: root.tls && CertificateFiles.locked(root.found, root.keyCarried ? root.pathOf(certificate) : root.pathOf(key))
    property Item browsingInto: null
    property var pickedFiles: []
    property bool rescan: false
    property string autoKey: ""
    property string autoCertificate: ""
    property string autoIdentity: ""
    property bool keyPasswordWarned: false
    property bool keyPasswordVisited: false

    onFoundChanged: {
        root.matchCertificate();
        root.matchKey();
        root.matchName();
    }

    onTlsChanged: {
        if (root.tls) {
            root.matchCertificate();
            root.matchName();
        } else if (identity.text && identity.text === root.autoIdentity) {
            identity.text = "";
            root.autoIdentity = "";
        }
    }

    function matchCertificate(): void {
        if (!root.tls)
            return;
        const current = root.pathOf(certificate);
        if (current && current !== root.autoCertificate)
            return;
        const want = CertificateFiles.easiest(root.found, Date.now(), 4);
        if (!want && current)
            return;
        root.autoCertificate = want;
        certificate.text = want ? CertificateFiles.shortPath(want, System.home) : "";
    }

    function matchName(): void {
        if (!root.tls)
            return;
        if (identity.text && identity.text !== root.autoIdentity)
            return;
        const want = CertificateFiles.holderAt(root.found, root.pathOf(certificate));
        root.autoIdentity = want;
        identity.text = want;
    }

    function scan(): void {
        if (files.running)
            root.rescan = true;
        else
            files.running = true;
    }

    function matchKey(): void {
        if (!root.tls)
            return;
        const current = root.pathOf(key);
        if (current && current !== root.autoKey)
            return;
        const want = CertificateFiles.keyFor(root.found, root.pathOf(certificate));
        root.autoKey = want;
        key.text = want ? CertificateFiles.shortPath(want, System.home) : "";
    }

    readonly property string autoKeyNote: {
        const path = root.pathOf(key);
        if (!root.autoKey || path !== root.autoKey)
            return "";
        const name = path.slice(path.lastIndexOf("/") + 1);
        const cert = root.pathOf(certificate);
        return path.slice(0, path.lastIndexOf("/")) === cert.slice(0, cert.lastIndexOf("/")) ? `${name}, found next to your certificate.` : `${name} fits your certificate.`;
    }

    Connections {
        target: keyPassword.input

        function onActiveFocusChanged(): void {
            if (keyPassword.input.activeFocus)
                root.keyPasswordVisited = true;
            else if (root.keyPasswordVisited && root.keyPasswordMissing)
                root.keyPasswordWarned = true;
        }
    }
    property string local: ""
    property string localField: ""
    property string autoServer: ""

    function pathOf(entry: Item): string {
        return CertificateFiles.fullPath(entry.text, System.home);
    }

    function pickFile(entry: Item, path: string): void {
        entry.text = CertificateFiles.shortPath(path, System.home);
        if (!root.found.some(f => f.path === path) && !root.pickedFiles.includes(path)) {
            root.pickedFiles = root.pickedFiles.concat([path]);
            root.scan();
        }
        if (root.localField === entry.field) {
            root.local = "";
            root.localField = "";
        }
    }

    readonly property bool wantsFiles: root.visible && !root.refusal && (root.tls || root.trustKey === "file")

    onWantsFilesChanged: if (root.wantsFiles)
        files.running = true

    function browse(entry: Item, title: string, pattern: string): void {
        if (chooser.running)
            return;
        root.browsingInto = entry;
        chooser.open(title, pattern);
    }

    function hintFor(listed: var): string {
        return listed.length || chooser.available ? "pick one below or type its path" : "type its full path";
    }

    function realmServer(): void {
        const found = root.schoolOf("", identity.text);
        const want = found ? found.suffix : "";
        const now = server.text.trim();
        if (now && now !== root.autoServer)
            return;
        server.text = want;
        root.autoServer = want;
    }

    function summary(room: real): string {
        const inner = root.innerChoices.length ? `/${root.innerLabel(root.innerName)}` : "";
        const method = root.methodName.toUpperCase() + inner;
        const name = server.text.trim();
        const full = [method, root.trustNames[root.trustKeys.indexOf(root.trustKey)], name].filter(p => p).join(" · ");
        if (!name || summaryInk.advanceWidth(full) <= room)
            return full;
        return `${method} · ${root.trustNames[root.trustKeys.indexOf(root.trustKey)]}\n${name}`;
    }

    implicitHeight: visible ? stack.implicitHeight : 0

    function form(): var {
        return {
            method: root.methodName,
            identity: identity.text,
            domain: server.text,
            trust: root.trustKey,
            authority: root.trustKey === "file" ? root.pathOf(authority) : "",
            certificate: root.tls ? root.pathOf(certificate) : "",
            key: !root.tls ? "" : root.keyCarried ? root.pathOf(certificate) : (root.pathOf(key) || root.pathOf(certificate)),
            locked: root.asksKeyPassword && !!keyPassword.text,
            inner: root.innerName,
            outer: root.tls ? "" : outer.text.trim()
        };
    }

    function fault(entry: Item, field: string, text: string): void {
        root.local = text;
        root.localField = field;
        if (entry !== server || !root.serverUp)
            root.more = true;
        entry.input.forceActiveFocus();
    }

    function submit(): void {
        if (root.refusal || root.busy)
            return;
        root.local = "";
        root.localField = "";
        if (root.trustKey === "file" && !root.pathOf(authority))
            return root.fault(authority, "authority", "Pick your school's root certificate file, or set trust back.");
        if (root.looksUp)
            return root.check(root.form());
        if (!root.needsServer && !root.readServer(server.text))
            return root.fault(server, "server", "That server name needs a dot, such as school.edu.");
        if (!root.filled || root.blocked)
            return;
        if (root.keyPasswordMissing) {
            root.keyPasswordWarned = true;
            keyPassword.input.forceActiveFocus();
            return;
        }
        if (root.needsServer)
            return root.fault(server, "server", "Fill in the server name your school's Wi-Fi guide gives.");
        root.accepted(root.form(), root.tls ? (root.asksKeyPassword ? keyPassword.text : "") : password.text);
    }

    onFillChanged: if (root.fill)
        server.text = root.fill

    readonly property bool surfaceActive: root.Window.active
    onSurfaceActiveChanged: if (root.surfaceActive && root.visible && !root.refusal)
        identity.input.forceActiveFocus()

    function focusFirst(): void {
        identity.input.forceActiveFocus();
    }

    function claim(): void {
        identity.text = "";
        password.text = "";
        keyPassword.text = "";
        outer.text = "";
        password.shown = false;
        published.text = "";
        server.text = root.fill || root.domain;
        root.autoServer = "";
        root.autoKey = "";
        root.autoCertificate = "";
        root.autoIdentity = "";
        root.keyPasswordWarned = false;
        root.keyPasswordVisited = false;
        root.local = "";
        root.localField = "";
        root.serverUp = root.needsServer;
        if (root.visible && !root.refusal) {
            Prompts.request(root);
            identity.input.forceActiveFocus();
            if (root.wantsFiles)
                files.running = true;
        } else {
            root.pickedFiles = [];
            root.browsingInto = null;
            chooser.stop();
            Prompts.release(root);
        }
    }

    onVisibleChanged: root.claim()
    Component.onCompleted: root.claim()
    Component.onDestruction: Prompts.release(root)

    Process {
        id: files

        command: ["sh", Quickshell.shellPath("scripts/certificate-files.sh")].concat(root.pickedFiles)

        stdout: StdioCollector {
            onStreamFinished: root.found = CertificateFiles.read(text)
        }

        onExited: if (root.rescan) {
            root.rescan = false;
            files.running = true;
        }
    }

    FileChooser {
        id: chooser

        holder: root
        onPicked: path => {
            if (root.browsingInto)
                root.pickFile(root.browsingInto, path);
        }
        onMissing: if (root.browsingInto)
            root.fault(root.browsingInto, root.browsingInto.field, "No file chooser here. Type the file's full path.")
    }

    component Entry: Item {
        id: entry

        property alias input: box
        property alias text: box.text
        property string label: ""
        property string hint: ""
        property bool secret: false
        property bool shown: false
        property bool warn: false
        property bool path: false
        property string field: ""

        property Item next: null

        implicitHeight: visible ? heading.height + field.height : 0

        StyledText {
            id: heading

            Accessible.ignored: true

            anchors.left: parent.left
            anchors.leftMargin: Appearance.padding.normal
            height: entry.label ? implicitHeight + Appearance.padding.small : 0
            visible: !!entry.label
            verticalAlignment: Text.AlignBottom
            text: entry.label
            color: Appearance.colour.textDim
            font.pixelSize: Appearance.font.size.small
        }

        Item {
            id: field

            anchors.top: heading.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: box.implicitHeight + Appearance.padding.normal * 2

            SquircleRect {
                anchors.fill: parent
                anchors.topMargin: Appearance.padding.small
                anchors.bottomMargin: Appearance.padding.small
                radius: Appearance.rounding.small
                color: entry.warn ? Appearance.colour.warningFill : Appearance.colour.fillStrong
                stroke: entry.warn ? Appearance.colour.warning : entry.path ? Appearance.colour.textFaint : "transparent"
                strokeWidth: entry.warn || entry.path ? Appearance.stroke.ring : 0
            }

            TextInput {
                id: box

                Accessible.role: entry.secret ? Accessible.Client : Accessible.EditableText
                Accessible.ignored: entry.secret
                Accessible.name: entry.label
                Accessible.description: entry.hint

                readonly property bool typable: true

                anchors.fill: parent
                anchors.leftMargin: Appearance.padding.normal
                anchors.rightMargin: entry.secret ? eye.width + Appearance.padding.normal * 2 + (caps.visible ? caps.width + Appearance.padding.small : 0) : Appearance.padding.normal

                verticalAlignment: TextInput.AlignVCenter
                echoMode: entry.secret && !entry.shown ? TextInput.Password : TextInput.Normal
                clip: true

                font.family: Appearance.font.family
                font.pixelSize: Appearance.font.size.small
                renderType: Text.NativeRendering
                color: Appearance.colour.text
                selectionColor: Appearance.colour.accent
                selectedTextColor: Appearance.colour.accentText

                KeyNavigation.tab: entry.next

                onAccepted: root.submit()

                Keys.onEscapePressed: root.cancelled()

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_CapsLock)
                        Qt.callLater(() => root.capsAsked());
                }

                onActiveFocusChanged: if (box.activeFocus && entry.secret)
                    root.capsAsked()

                StyledText {
                    Accessible.ignored: true
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !box.text && !box.activeFocus
                    text: entry.hint
                    color: Appearance.colour.textFaint
                    font.pixelSize: Appearance.font.size.small
                }
            }

            Item {
                Accessible.role: Accessible.EditableText
                Accessible.ignored: !entry.secret
                Accessible.name: entry.label
                Accessible.description: "Password, text stays hidden"
                Accessible.editable: true
                Accessible.focused: box.activeFocus

                anchors.fill: parent
                visible: entry.secret
            }

            Icon {
                id: caps

                Accessible.role: Accessible.StaticText
                Accessible.name: "Caps lock is on"

                anchors.right: eye.left
                anchors.rightMargin: Appearance.padding.small
                anchors.verticalCenter: parent.verticalCenter

                visible: entry.secret && box.activeFocus && root.capsLock
                name: "keyboard_capslock"
                color: Appearance.colour.warning

                HoverTip {
                    text: "caps lock is on"
                }
            }

            Icon {
                id: eye

                Accessible.role: Accessible.Button
                Accessible.name: entry.shown ? "Hide password" : "Show password"
                Accessible.onPressAction: entry.shown = !entry.shown

                anchors.right: parent.right
                anchors.rightMargin: Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter

                visible: entry.secret
                name: entry.shown ? "visibility_off" : "visibility"
                color: Appearance.colour.textDim

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Appearance.padding.small
                    cursorShape: Qt.PointingHandCursor
                    onClicked: entry.shown = !entry.shown
                }

                HoverTip {
                    text: entry.shown ? "hide" : "show"
                }
            }
        }
    }

    Column {
        id: stack

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        FormLine {
            visible: !!root.refusal
            text: root.refusal
            color: Appearance.colour.textDim
        }

        Item {
            width: parent.width
            visible: !!root.refusal
            implicitHeight: visible ? close.implicitHeight + Appearance.padding.small * 2 : 0

            Button {
                id: close

                anchors.left: parent.left
                anchors.leftMargin: Appearance.padding.normal
                anchors.verticalCenter: parent.verticalCenter

                size: 0
                text: "Close"
                onClicked: root.cancelled()
            }
        }

        Item {
            width: parent.width
            implicitHeight: fields.implicitHeight
            visible: !root.refusal

            Column {
                id: fields

                width: parent.width
                spacing: 0

                Item {
                    width: parent.width
                    implicitHeight: Math.max(intro.implicitHeight, shut.implicitHeight)

                    FormLine {
                        id: intro

                        width: parent.width
                        rightPadding: shut.width + Appearance.padding.normal
                        text: root.tls ? `Sign in to ${root.placeholder} with a certificate from your school or work.` : `Sign in to ${root.placeholder} with your ${root.school ? root.school.school : "school or work"} account.`
                        color: Appearance.colour.textDim
                    }

                    Button {
                        id: shut

                        Accessible.name: "Close"

                        anchors.right: parent.right
                        anchors.rightMargin: Appearance.padding.small
                        y: Appearance.padding.small / 2
                        size: 0
                        style: "bare"
                        icon: "close"
                        onClicked: root.cancelled()

                        HoverTip {
                            text: "close"
                        }
                    }
                }

                FormLine {
                    visible: !!root.note
                    text: root.note
                    color: root.noteIsTrouble || root.noteWarns ? Appearance.colour.warning : Appearance.colour.textDim
                }

                Entry {
                    id: identity

                    width: parent.width
                    label: root.tls ? "Name on your certificate" : root.school ? `${root.school.school} username or email` : "Username or email"
                    hint: root.tls ? "" : root.school ? `username@${root.school.suffix}` : "name@school.edu"
                    next: root.tls ? certificate.input : password.input
                    onTextChanged: root.realmServer()
                }

                FormLine {
                    visible: root.tls && !!identity.text && identity.text === root.autoIdentity
                    text: "Read from your certificate. Change it if your school's guide gives another name."
                }

                Entry {
                    id: certificate

                    width: parent.width
                    visible: root.tls
                    label: "Certificate file"
                    hint: root.hintFor(root.clients)
                    path: true
                    field: "certificate"
                    next: root.keyCarried ? keyPassword.input : key.input
                    onTextChanged: {
                        root.keyPasswordWarned = false;
                        root.keyPasswordVisited = false;
                        root.matchKey();
                        root.matchName();
                    }
                }

                FormLine {
                    visible: !chooser.available && certificate.visible
                    text: "Type the path, or install a file chooser such as zenity to browse."
                }

                FileChips {
                    visible: root.tls
                    files: root.clients
                    lead: "Certificates found:"
                    picked: root.pathOf(certificate)
                    canBrowse: chooser.available
                    choosing: chooser.running
                    browsing: chooser.running && root.browsingInto === certificate
                    onPick: path => root.pickFile(certificate, path)
                    onCancel: chooser.stop()
                    onBrowse: root.browse(certificate, "Pick your certificate", "*.p12 *.pfx *.pem *.crt *.cer")
                }

                FormLine {
                    visible: root.localField === "certificate"
                    text: root.local
                    color: Appearance.colour.warning
                }

                Entry {
                    id: key

                    width: parent.width
                    visible: root.tls && !root.keyCarried
                    label: "Key file, if separate"
                    hint: root.hintFor(root.keys)
                    path: true
                    field: "key"
                    next: keyPassword.input
                    onTextChanged: {
                        root.keyPasswordWarned = false;
                        root.keyPasswordVisited = false;
                    }
                }

                FormLine {
                    visible: !chooser.available && key.visible
                    text: "Type the path, or install a file chooser such as zenity to browse."
                }

                FormLine {
                    visible: key.visible && !!root.autoKeyNote
                    text: root.autoKeyNote
                    color: Appearance.colour.textDim
                }

                FileChips {
                    visible: root.tls && !root.keyCarried
                    files: root.keys
                    lead: "Keys found:"
                    picked: root.pathOf(key)
                    canBrowse: chooser.available
                    choosing: chooser.running
                    browsing: chooser.running && root.browsingInto === key
                    onPick: path => root.pickFile(key, path)
                    onCancel: chooser.stop()
                    onBrowse: root.browse(key, "Pick your key file", "*.key *.pem")
                }

                FormLine {
                    visible: root.localField === "key"
                    text: root.local
                    color: Appearance.colour.warning
                }

                Entry {
                    id: keyPassword

                    width: parent.width
                    visible: root.asksKeyPassword
                    label: `Password for ${root.keyPath.slice(root.keyPath.lastIndexOf("/") + 1)}`
                    hint: root.keyLocked ? "" : "if it has one"
                    secret: true
                    next: identity.input
                }

                FormLine {
                    visible: root.keyPasswordMissing && !root.keyPasswordWarned
                    text: "This key is locked. Enter its password."
                    color: Appearance.colour.textDim
                }

                FormWarning {
                    visible: root.keyPasswordMissing && root.keyPasswordWarned
                    text: "This key is locked. Enter its password."
                }

                Entry {
                    id: password

                    width: parent.width
                    visible: !root.tls
                    label: "Password"
                    secret: true
                    next: identity.input
                }

                Item {
                    id: upSlot

                    width: parent.width
                    implicitHeight: root.serverUp ? serverBlock.implicitHeight : 0
                }

                Item {
                    width: parent.width
                    implicitHeight: Math.max(moreLabel.implicitHeight, opener.implicitHeight) + Appearance.padding.small * 2

                    FontMetrics {
                        id: summaryInk

                        font: moreLabel.font
                    }

                    StyledText {
                        id: moreHead

                        Accessible.ignored: true

                        anchors.left: parent.left
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter

                        text: "More"
                        color: Appearance.colour.textDim
                        font.pixelSize: Appearance.font.size.small
                    }

                    StyledText {
                        id: moreLabel

                        anchors.left: moreHead.right
                        anchors.leftMargin: Appearance.padding.large
                        anchors.right: opener.left
                        anchors.rightMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter

                        visible: !root.more
                        text: root.summary(moreLabel.width)
                        wrapMode: Text.Wrap
                        color: Appearance.colour.textDim
                        font.pixelSize: Appearance.font.size.small
                    }

                    Expander {
                        id: opener

                        Accessible.name: "More"

                        anchors.right: parent.right
                        anchors.rightMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter

                        open: root.more
                        tip: root.more ? "less" : "more"
                        onToggled: root.more = !root.more
                    }

                    MouseArea {
                        Accessible.ignored: true
                        anchors.left: parent.left
                        anchors.right: opener.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.more = !root.more
                    }
                }

                Column {
                    width: parent.width
                    visible: root.more
                    spacing: 0

                    Item {
                        id: moreSlot

                        width: parent.width
                        implicitHeight: root.serverUp ? 0 : serverBlock.implicitHeight

                        Column {
                            id: serverBlock

                            parent: root.serverUp ? upSlot : moreSlot
                            width: parent.width
                            spacing: 0

                            Entry {
                                id: server

                                width: parent.width
                                warn: root.needsServer
                                label: "Server name"
                                hint: "such as school.edu"
                                next: root.trustKey === "file" ? authority.input : identity.input
                            }

                            FormWarning {
                                visible: root.needsServer && root.localField !== "server"
                                text: root.looksUp ? "Enter the server name to connect, or look it up. It stops a look-alike network posing as this one." : "A server name stops a look-alike network posing as this one. Your school's Wi-Fi guide gives it."
                            }

                            FormLine {
                                visible: root.localField === "server"
                                text: root.local
                                color: Appearance.colour.warning
                            }

                            FormLine {
                                visible: root.serverChecked
                                text: root.tls ? "Your certificate only goes to a server with this name." : "Your password only goes to a server with this name."
                            }
                        }
                    }

                    FormLine {
                        visible: root.plainInside
                        text: "With TTLS and PAP, your password is sent as typed inside the tunnel."
                    }

                    FormChoice {
                        width: parent.width
                        label: "Trust"
                        options: root.trustNames
                        current: root.trustKeys.indexOf(root.trustKey)
                        onPicked: i => {
                            root.trust = root.trustKeys[i];
                            if (root.trust === "file")
                                authority.input.forceActiveFocus();
                        }
                    }

                    Entry {
                        id: authority

                        width: parent.width
                        visible: root.trustKey === "file"
                        label: "Your school's root certificate file"
                        hint: root.hintFor(root.authorities)
                        path: true
                        field: "authority"
                        next: published.visible ? published.input : identity.input
                    }

                    FormLine {
                        visible: !chooser.available && authority.visible
                        text: "Type the path, or install a file chooser such as zenity to browse."
                    }

                    FileChips {
                        visible: root.trustKey === "file"
                        files: root.authorities
                        lead: "Root certificates found:"
                        picked: root.pathOf(authority)
                        canBrowse: chooser.available
                        choosing: chooser.running
                        browsing: chooser.running && root.browsingInto === authority
                        onPick: path => root.pickFile(authority, path)
                        onCancel: chooser.stop()
                        onBrowse: root.browse(authority, "Pick your school's root certificate", "*.pem *.crt *.cer *.der")
                    }

                    FormLine {
                        visible: root.rootsUnrelated
                        text: `None of these look like the root for ${root.readServer(server.text)}. Your school's Wi-Fi guide says which file to use.`
                        color: Appearance.colour.textDim
                    }

                    FormLine {
                        visible: root.localField === "authority"
                        text: root.local
                        color: Appearance.colour.warning
                    }

                    FormLine {
                        visible: !!root.authorityPrint
                        text: `SHA-256 fingerprint\n${CertificateFiles.printLines(root.authorityPrint)}`
                        color: Appearance.colour.textDim
                    }

                    Entry {
                        id: published

                        width: parent.width
                        visible: !!root.authorityPrint
                        warn: root.printDiffers
                        label: "Fingerprint from your school"
                        hint: "optional, paste it to compare"
                        field: "published"
                        next: identity.input
                    }

                    FormLine {
                        visible: root.printVerdict === "match"
                        text: "Matches exactly. This is the root your school published."
                        color: Appearance.colour.text
                    }

                    FormWarning {
                        visible: root.printDiffers
                        text: "Does not match. This file is not the root your school published."
                    }

                    FormLine {
                        visible: root.printVerdict === "sha1" || root.printVerdict === "short"
                        text: root.printVerdict === "sha1" ? "That is a SHA-1 fingerprint. Ask for the SHA-256 one, 64 characters long." : "A SHA-256 fingerprint is 64 characters long. Paste all of it."
                        color: Appearance.colour.textDim
                    }

                    FormChoice {
                        width: parent.width
                        visible: root.methods.length > 1
                        label: "Sign-in method"
                        options: root.methods.map(m => m.toUpperCase())
                        current: root.method
                        onPicked: i => root.method = i
                    }

                    FormChoice {
                        width: parent.width
                        visible: root.innerChoices.length > 1
                        label: "Phase 2"
                        options: root.innerChoices.map(i => root.innerLabel(i))
                        current: root.innerChoices.indexOf(root.innerName)
                        onPicked: i => root.inner = Object.assign({}, root.inner, {
                                [root.methodName]: root.innerChoices[i]
                            })
                    }

                    Entry {
                        id: outer

                        width: parent.width
                        visible: !root.tls
                        label: "Anonymous identity"
                        hint: root.outerDefault || "same as your username"
                        field: "outer"
                        next: identity.input
                    }

                    FormLine {
                        visible: !root.tls
                        text: "Sent before the tunnel opens, so anyone nearby can read it."
                    }
                }

                Item {
                    width: parent.width
                    visible: !!root.suggestion && server.text.trim() !== root.suggestion
                    implicitHeight: visible ? use.implicitHeight + Appearance.padding.small * 2 : 0

                    Button {
                        id: use

                        anchors.left: parent.left
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter

                        size: 0
                        style: "bare"
                        text: `Use ${root.suggestion} anyway`
                        onClicked: server.text = root.suggestion
                    }
                }

                Item {
                    width: parent.width
                    implicitHeight: act.implicitHeight + Appearance.padding.small * 2

                    Button {
                        id: act

                        anchors.left: parent.left
                        anchors.leftMargin: Appearance.padding.normal
                        anchors.right: parent.right
                        anchors.rightMargin: Appearance.padding.normal
                        anchors.verticalCenter: parent.verticalCenter

                        style: act.interactive ? "accent" : "ring"
                        opacity: act.interactive ? 1 : 0.75
                        interactive: !root.busy && !root.blocked && (root.looksUp || root.filled)
                        text: root.busy ? (root.checking ? "Looking…" : "Connecting…") : root.looksUp ? (root.suggestion ? "Look up again" : "Look up the server") : "Connect"
                        onClicked: root.submit()
                    }
                }

                FormLine {
                    visible: !root.busy && !!root.blockReason && (root.started || !!root.fileProblem)
                    text: `Connect is off: ${root.blockReason}`
                    color: Appearance.colour.textDim
                }

                FormLine {
                    visible: root.looksUp && !root.busy && !root.blocked
                    text: "Looking up sends nothing secret, but your Wi-Fi drops for a moment."
                }
            }
        }
    }
}
