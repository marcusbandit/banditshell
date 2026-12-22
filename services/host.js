.pragma library

function serviceOf(name) {
    const dot = name.indexOf(".");
    return dot < 0 ? "settings" : name.slice(0, dot);
}

function actionOf(name) {
    return name.slice(name.indexOf(".") + 1);
}

function parse(text) {
    try {
        const data = JSON.parse(text);
        return data && typeof data === "object" ? data : null;
    } catch (e) {
        return null;
    }
}

function enqueue(asks, ask) {
    const last = asks[asks.length - 1];
    const replaces = ask.latest && last && last.latest && last.verb === ask.verb && last.name === ask.name;
    return (replaces ? asks.slice(0, -1) : asks).concat([ask]);
}

function greeting(session) {
    return `attached ${session}`;
}

function appOf(body) {
    const pid = parse(body)?.app;
    return Number.isInteger(pid) && pid > 0 ? pid : 0;
}
