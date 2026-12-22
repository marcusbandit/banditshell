function band(strength, steps) {
    const percent = Math.round((strength || 0) * 100);
    return Math.ceil(percent / (100 / steps));
}

function collapse(networks) {
    const best = new Map();
    for (const network of networks) {
        if (!network || !network.name)
            continue;
        const held = best.get(network.name);
        if (!held || (network.connected && !held.connected) || (!held.connected && network.signalStrength > held.signalStrength))
            best.set(network.name, network);
    }
    return Array.from(best.values());
}

function compareNames(a, b) {
    return a.localeCompare(b) || (a < b ? -1 : a > b ? 1 : 0);
}

function arrange(networks, steps) {
    return collapse(networks).map(network => ({
        network: network,
        band: band(network.signalStrength, steps)
    })).sort((a, b) => {
        if (!!a.network.connected !== !!b.network.connected)
            return a.network.connected ? -1 : 1;
        if (!!a.network.known !== !!b.network.known)
            return a.network.known ? -1 : 1;
        if (a.band !== b.band)
            return b.band - a.band;
        return compareNames(a.network.name, b.network.name);
    }).map(entry => entry.network);
}

function same(previous, next) {
    if (!previous || previous.length !== next.length)
        return false;
    for (let i = 0; i < next.length; i++) {
        if (previous[i] !== next[i])
            return false;
    }
    return true;
}

function settle(previous, next) {
    return same(previous, next) ? previous : next;
}

function pick(names, networks) {
    const byName = new Map();
    for (const network of networks)
        byName.set(network.name, network);
    const picked = [];
    for (const name of names) {
        const network = byName.get(name);
        if (network)
            picked.push(network);
    }
    return picked;
}

function escapeSecret(secret) {
    let escaped = "";
    for (let i = 0; i < secret.length; i++) {
        const character = secret[i];
        const code = secret.charCodeAt(i);
        if (character === "\\")
            escaped += "\\\\";
        else if (code <= 0x20 || code === 0x7f)
            escaped += "\\" + ("00" + code.toString(8)).slice(-3);
        else
            escaped += character;
    }
    return escaped;
}

function secretLine(property, secret) {
    return `${property}:${escapeSecret(String(secret ?? ""))}\n`;
}

const SIGN_IN_METHODS = {
    wpa: ["peap", "ttls", "tls"],
    wep: ["peap", "ttls", "tls"],
    suiteb: ["tls"]
};

const KEY_MANAGEMENT = {
    wpa: "wpa-eap",
    wep: "ieee8021x",
    suiteb: "wpa-eap-suite-b-192"
};

const INNER_METHODS = {
    peap: ["mschapv2", "gtc"],
    ttls: ["pap", "mschapv2"]
};

const INNER_NAMES = {
    mschapv2: "MSCHAPv2",
    pap: "PAP",
    gtc: "GTC"
};

const KNOWN_SERVERS = {
    DTUsecure: "dtu.dk"
};

const SCHOOL_CERTIFICATES = [
    {
        school: "DTU",
        suffix: "dtu.dk",
        file: "dtu-root-ca-01.pem",
        sha256: "ad61accf9a75deca01522ec5f6f95500c73f65c116149c09a6ac5aef410a0fe2"
    }
];

const UNMATCHABLE_SERVER = "server-check.invalid";

function signInMethods(kind) {
    return SIGN_IN_METHODS[kind] || [];
}

function signInRefusal(kind) {
    if (kind === "leap")
        return "LEAP lets anyone nearby work out the password, so this network cannot be joined from here. Ask whoever runs it to switch to WPA2 or WPA3 Enterprise.";
    if (!KEY_MANAGEMENT[kind])
        return "This kind of sign-in cannot be joined from here yet.";
    return "";
}

function innerMethods(method) {
    return INNER_METHODS[method] || [];
}

function innerName(inner) {
    return INNER_NAMES[inner] || String(inner ?? "").toUpperCase();
}

function innerMethod(method, inner) {
    const allowed = innerMethods(method);
    return allowed.includes(inner) ? inner : allowed[0] || "";
}

function knownServer(name) {
    return Object.prototype.hasOwnProperty.call(KNOWN_SERVERS, name) ? KNOWN_SERVERS[name] : "";
}

function serverDomain(text) {
    const name = String(text ?? "").trim().toLowerCase().replace(/^[a-z]+:\/\//, "").replace(/[\/:].*$/, "").replace(/^[*.]+/, "").replace(/\.+$/, "");
    return /^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$/.test(name) ? name : "";
}

function underDomain(name, suffix) {
    return !!name && (name === suffix || name.endsWith(`.${suffix}`));
}

function schoolCertificate(domain) {
    const name = serverDomain(domain);
    return SCHOOL_CERTIFICATES.find(entry => underDomain(name, entry.suffix)) || null;
}

function realmOf(identity) {
    const text = String(identity ?? "");
    return text.includes("@") ? serverDomain(text.slice(text.lastIndexOf("@") + 1)) : "";
}

function schoolFor(domain, identity) {
    return serverDomain(domain) ? schoolCertificate(domain) : schoolCertificate(realmOf(identity));
}

function trustedAuthority(form, home, certificates) {
    if (form?.trust === "school") {
        const entry = schoolCertificate(form.domain);
        return entry && certificates ? `${certificates}/${entry.file}` : null;
    }
    if (form?.trust === "file")
        return filePath(form.authority, home) || null;
    return "";
}

function checkAuthority(form, home, certificates) {
    if (form?.trust === "school") {
        const entry = schoolFor(form.domain, form.identity);
        return entry && certificates ? `${certificates}/${entry.file}` : null;
    }
    return trustedAuthority(form, home, certificates);
}

function serverMatch(server, identity) {
    const realm = realmOf(identity);
    if (!server)
        return { state: "none", realm: realm, fill: "" };
    if (!realm)
        return { state: "unknown", realm: "", fill: "" };
    return underDomain(server, realm) ? { state: "match", realm: realm, fill: realm } : { state: "mismatch", realm: realm, fill: "" };
}

function filePath(text, home) {
    const path = String(text ?? "").trim();
    if (path === "~" || path.startsWith("~/"))
        return home ? home + path.slice(1) : "";
    return path.startsWith("/") ? path : "";
}

function outerIdentity(method, identity) {
    if (method !== "peap" && method !== "ttls")
        return "";
    const text = String(identity ?? "");
    const realm = text.slice(text.lastIndexOf("@") + 1);
    return text.includes("@") && /^[^\s@]+$/.test(realm) ? `anonymous@${realm}` : "anonymous";
}

function outerIdentityFor(method, identity, typed) {
    if (method !== "peap" && method !== "ttls")
        return "";
    const text = String(typed ?? "").trim();
    if (!text)
        return outerIdentity(method, identity);
    return /^\S+$/.test(text) ? text : null;
}

function signInReady(kind, form) {
    const method = form?.method;
    if (!KEY_MANAGEMENT[kind] || !signInMethods(kind).includes(method) || !form.identity)
        return false;
    if (!serverDomain(form.domain) || outerIdentityFor(method, form.identity, form.outer) === null)
        return false;
    return method !== "tls" || (!!form.certificate && !!form.key);
}

function signInArgs(kind, form) {
    if (!signInReady(kind, form))
        return null;
    const method = form.method;
    const tls = method === "tls";
    return ["connection.auth-retries", "1",
        "wifi-sec.key-mgmt", KEY_MANAGEMENT[kind],
        "wifi-sec.auth-alg", kind === "wep" ? "open" : "",
        "wifi-sec.pmf", kind === "suiteb" ? "required" : "default",
        "802-1x.eap", method,
        "802-1x.identity", form.identity,
        "802-1x.anonymous-identity", outerIdentityFor(method, form.identity, form.outer),
        "802-1x.phase2-auth", innerMethod(method, form.inner),
        "802-1x.system-ca-certs", form.authority ? "no" : "yes",
        "802-1x.ca-cert", form.authority || "",
        "802-1x.domain-suffix-match", serverDomain(form.domain),
        "802-1x.client-cert", tls ? form.certificate : "",
        "802-1x.private-key", tls ? form.key : "",
        "802-1x.password", "",
        "802-1x.private-key-password", "",
        "802-1x.private-key-password-flags", tls && !form.locked ? "not-required" : "none"];
}

function checkIdentity(form) {
    return outerIdentityFor("peap", form?.identity, form?.outer);
}

function serverCheckArgs(kind, form) {
    const outer = checkIdentity(form);
    if ((kind !== "wpa" && kind !== "wep") || outer === null)
        return null;
    return ["connection.autoconnect", "no",
        "connection.auth-retries", "1",
        "wifi-sec.key-mgmt", KEY_MANAGEMENT[kind],
        "wifi-sec.auth-alg", kind === "wep" ? "open" : "",
        "802-1x.eap", "peap,ttls",
        "802-1x.identity", outer,
        "802-1x.anonymous-identity", outer,
        "802-1x.phase2-auth", "mschapv2",
        "802-1x.system-ca-certs", form?.authority ? "no" : "yes",
        "802-1x.ca-cert", form?.authority || "",
        "802-1x.domain-suffix-match", UNMATCHABLE_SERVER,
        "802-1x.password", ""];
}

function serverCheckSecrets(form) {
    const outer = checkIdentity(form) ?? "anonymous";
    return secretLine("802-1x.identity", outer) + secretLine("802-1x.password", "never-sent");
}

function signInSecrets(method, identity, password) {
    const secret = method === "tls" ? "802-1x.private-key-password" : "802-1x.password";
    return secretLine("802-1x.identity", identity) + secretLine(secret, password);
}

function commonName(subject) {
    const pattern = /(?:^|[\/,]\s*)CN=([^\/,]*)/g;
    let name = "";
    for (let found = pattern.exec(String(subject ?? "")); found; found = pattern.exec(String(subject ?? "")))
        name = found[1].trim();
    return name;
}

function troubleKind(reason, err) {
    if (reason === 9 || reason === 10 || reason === 5 || reason === 6 || /mismatch/i.test(err))
        return "name";
    if (reason === 3 || reason === 4 || /expired|not yet valid/i.test(err))
        return "expired";
    if (reason === 1 || /issuer|self.signed|untrusted|unable to get/i.test(err))
        return "untrusted";
    return "refused";
}

function serverTrouble(log, device) {
    let chain = [];
    let names = [];
    let trouble = null;
    for (const line of String(log ?? "").split("\n")) {
        if (device && !line.startsWith(`${device}: `))
            continue;
        if (line.includes("CTRL-EVENT-EAP-STARTED")) {
            chain = [];
            names = [];
            trouble = null;
            continue;
        }
        const cert = line.match(/CTRL-EVENT-EAP-PEER-CERT depth=(\d+) subject='([^']*)'/);
        if (cert) {
            chain[Number(cert[1])] = commonName(cert[2]);
            continue;
        }
        const alt = line.match(/CTRL-EVENT-EAP-PEER-ALT depth=0 DNS:(\S+)/);
        if (alt) {
            names.push(alt[1].toLowerCase());
            continue;
        }
        const failed = line.match(/CTRL-EVENT-EAP-TLS-CERT-ERROR reason=(\d+) depth=(\d+) subject='([^']*)' err='([^']*)'/);
        if (!failed)
            continue;
        const depth = Number(failed[2]);
        chain[depth] = commonName(failed[3]);
        const top = chain.filter(n => n).slice(-1)[0] || "";
        trouble = {
            kind: troubleKind(Number(failed[1]), failed[4]),
            server: serverDomain(names[0] || chain[0]),
            authority: depth > 0 || chain.length > 1 ? top : ""
        };
    }
    return trouble;
}

const SERVER_LABELS = {
    name: "server did not match",
    untrusted: "server not trusted",
    expired: "server out of date",
    refused: "server refused"
};

function serverLabel(trouble) {
    return trouble ? SERVER_LABELS[trouble.kind] || SERVER_LABELS.refused : "";
}

function serverMessage(trouble, domain) {
    if (!trouble)
        return "";
    const by = trouble.authority ? `, vouched for by ${trouble.authority}` : "";
    switch (trouble.kind) {
    case "name":
        return `The server answered as ${trouble.server || "something else"}${domain ? `, not ${domain}` : ""}${by}. Your password was not sent.`;
    case "untrusted":
        return `This computer does not trust the chain the server sent${trouble.authority ? `, which ends at ${trouble.authority}` : ""}. Under More, set trust to a file and pick your school's root certificate; its Wi-Fi guide has it. Your password was not sent.`;
    case "expired":
        return "The server's certificate has run out of date. Your password was not sent.";
    }
    return "The server's certificate was refused. Your password was not sent.";
}

function serverSeenMessage(trouble, identity) {
    if (!trouble)
        return "Could not see the server's name. Your school's Wi-Fi guide lists it.";
    if (trouble.kind === "name" && trouble.server) {
        const match = serverMatch(trouble.server, identity);
        const by = trouble.authority ? `, vouched for by ${trouble.authority}` : "";
        if (match.state === "match")
            return `It answered as ${trouble.server}${by}. That matches ${match.realm}, the school in your username, so the server name is filled in.`;
        if (match.state === "mismatch")
            return `It answered as ${trouble.server}, which is not part of ${match.realm}, the school in your username. A look-alike network would do this. Only use it if your school's Wi-Fi guide names this server.`;
        return `It answered as ${trouble.server}${by}. Your username has no @school part to check it against, so check the name with your school's Wi-Fi guide.`;
    }
    if (trouble.kind === "name")
        return "It answered under no name this form can use. Your school's Wi-Fi guide lists the server name.";
    return serverMessage(trouble, "");
}

const JOIN_FAILURES = {
    password: "wrong password",
    timeout: "no answer",
    lost: "it went away",
    hungup: "it hung up"
};

const JOIN_REASONS = {
    password: "The password did not work",
    timeout: "The router did not answer",
    lost: "The network went out of range",
    hungup: "The router dropped the connection"
};

function failureLabel(kind) {
    return JOIN_FAILURES[kind] || "could not join";
}

function failureMessage(name, kind) {
    return `${name}: ${failureLabel(kind)}`;
}

function failureReason(kind) {
    return JOIN_REASONS[kind] || "Something went wrong while joining";
}

function parseAddresses(text, name) {
    let list = [];
    try {
        list = JSON.parse(text);
    } catch (e) {
        return { v4: "", v6: "" };
    }
    const found = { v4: "", v6: "" };
    for (const device of Array.isArray(list) ? list : []) {
        if (name && device?.ifname !== name)
            continue;
        for (const info of device?.addr_info ?? []) {
            if (!info?.local || info.scope === "link" || info.scope === "host")
                continue;
            if (info.family === "inet" && !found.v4)
                found.v4 = info.local;
            else if (info.family === "inet6" && !found.v6)
                found.v6 = info.local;
        }
    }
    return found;
}

function parseHiddenEvent(line) {
    try {
        const event = JSON.parse(line);
        return event && typeof event.event === "string" ? event : null;
    } catch (e) {
        return null;
    }
}

function qrSecurity(type) {
    const kind = String(type || "").toUpperCase();
    if (kind === "NOPASS" || kind === "")
        return "open";
    if (kind === "WPA" || kind === "WPA2")
        return "wpa";
    if (kind === "SAE" || kind === "WPA3")
        return "sae";
    return "";
}

function parseCard(text) {
    const raw = String(text ?? "").trim();
    if (raw.slice(0, 5).toUpperCase() !== "WIFI:")
        return null;
    const body = raw.slice(5);
    const card = { ssid: "", security: "", password: "", hidden: false };
    const keep = (key, value) => {
        if (key === "S")
            card.ssid = value;
        else if (key === "T")
            card.security = value.toUpperCase();
        else if (key === "P")
            card.password = value;
        else if (key === "H")
            card.hidden = value.toLowerCase() === "true";
    };
    let key = "";
    let buf = "";
    let onKey = true;
    for (let i = 0; i < body.length; i++) {
        const c = body[i];
        if (c === "\\") {
            buf += body[++i] ?? "";
            continue;
        }
        if (onKey) {
            if (c === ";")
                continue;
            if (c === ":") {
                key = buf.toUpperCase();
                buf = "";
                onKey = false;
                continue;
            }
            buf += c;
            continue;
        }
        if (c === ";") {
            keep(key, buf);
            key = "";
            buf = "";
            onKey = true;
            continue;
        }
        buf += c;
    }
    if (!onKey)
        keep(key, buf);
    return card.ssid ? card : null;
}

function escapeCard(text) {
    return String(text ?? "").replace(/([\\;,:"])/g, "\\$1");
}

function cardText(kind, ssid, secret) {
    if (!ssid)
        return "";
    const head = `WIFI:T:${kind};S:${escapeCard(ssid)};`;
    if (kind === "nopass")
        return `${head};`;
    return secret ? `${head}P:${escapeCard(secret)};;` : "";
}

const DEVICE_STAGES = [
    [/^connecting \(prepare\)$/, "prepare"],
    [/^connecting \(configuring\)$/, "configure"],
    [/^connecting \(need authentication\)$/, "auth"],
    [/^connecting \(getting IP configuration\)$/, "address"],
    [/^connecting \(checking IP connectivity\)$/, "check"],
    [/^connecting \(starting secondary connections\)$/, "secondary"],
    [/^connected\b/, "connected"],
    [/^deactivating\b/, "leaving"],
    [/^disconnected$/, "disconnected"],
    [/^connection failed$|^failed$/, "failed"],
    [/^unavailable$|^unmanaged$/, "unavailable"]
];

function parseDeviceStage(line) {
    const m = /^([^\s:]+): (.+)$/.exec(String(line ?? "").trim());
    if (!m)
        return null;
    for (const [pattern, stage] of DEVICE_STAGES)
        if (pattern.test(m[2]))
            return { device: m[1], stage: stage };
    return null;
}

const LINKED = ["address", "check", "secondary", "connected"];
const ADDRESSED = ["check", "secondary", "connected"];

function joinSteps(state) {
    const s = state ?? {};
    const steps = [];
    const linked = !!s.connected || LINKED.includes(s.stage);
    const addressed = !!s.connected || ADDRESSED.includes(s.stage);
    const joining = !!s.started && !s.asking;
    const step = (key, label, state, note) => steps.push({ key, label, state, note: note ?? "" });
    const pick = (done, active) => done ? "done" : active ? "active" : "waiting";

    if (s.asks)
        step("secret", s.asks === "identity" ? "Sign in" : "Password", pick(!s.asking, s.asking), s.asking ? s.warning ?? "" : "");
    step("link", s.looking ? "Looking for the network" : "Connecting", pick(linked, joining && !linked));
    step("address", "Getting an address", pick(addressed, joining && linked && !addressed));
    if (s.checks) {
        const known = s.connectivity === "full" || s.connectivity === "portal";
        const cut = addressed && !known && !!s.settled;
        step("internet", "Checking the internet", cut ? "warning" : pick(addressed && known, joining && addressed && !known), cut ? "This network has no internet" : "");
        if (s.portalSeen || s.connectivity === "portal")
            step("portal", "Sign in on the network's page", pick(addressed && s.connectivity === "full", addressed && s.connectivity === "portal"));
    }
    if (s.failure && !s.asking) {
        const at = steps.find(st => st.state === "active") ?? steps.find(st => st.state === "waiting");
        if (at) {
            at.state = "failed";
            at.note = s.failure;
        }
    }
    return steps;
}

function joinPhase(steps) {
    const list = steps ?? [];
    if (list.some(st => st.state === "failed"))
        return "failed";
    const active = list.find(st => st.state === "active");
    if (active)
        return active.key === "secret" ? "asking" : active.key === "portal" ? "portal" : "joining";
    if (list.some(st => st.state === "waiting"))
        return "idle";
    return list.some(st => st.state === "warning") ? "offline" : "online";
}

function codesIn(output) {
    const found = [];
    for (const line of String(output ?? "").split("\n")) {
        const text = line.trim();
        if (!text)
            continue;
        if (text[0] !== "{") {
            found.push(text);
            continue;
        }
        try {
            const read = JSON.parse(text);
            if (typeof read?.Text === "string" && read.Text)
                found.push(read.Text);
        } catch (e) {
            found.push(text);
        }
    }
    return found;
}

function cardIn(output) {
    for (const text of codesIn(output)) {
        const card = parseCard(text);
        if (card)
            return card;
    }
    return null;
}
