.pragma library

var FENCED = /^ {0,3}(`{3,}|~{3,})[^\n]*\n[\s\S]*?^ {0,3}\1[ \t]*$/m;
var FENCES = new RegExp(FENCED.source, "gm");
var STRONG = [/(^|[^*\w])\*\*[^\s*][^*\n]*\*\*(?![*\w])/, /\[[^\]\n]+\]\((?:https?:\/\/|mailto:)[^)\s]+\)/, /^ {0,3}\|?[ \t]*:?-{3,}:?[ \t]*\|[ \t:|-]*$/m];
var WEAK = [/^ {0,3}#{1,6} +\S/m, /^[ \t]*[-*+] +\S[^\n]*\n(?:[ \t]*\n)?[ \t]*[-*+] +\S/m, /^ {0,3}\d{1,3}[.)] +\S[^\n]*\n(?:[ \t]*\n)?(?: {2,}[^\n]*\n)* {0,3}\d{1,3}[.)] +\S/m, /(^|[^`])`[^`\n]+`(?!`)/, /^ {0,3}> +\S/m];
var NEVER = /^\s*(?:#!|<[?!a-z]|diff --git |--- a\/|@@ )/i;
var PROBE = 8000;

function hits(rules, text) {
    return rules.filter(function (rule) {
        return rule.test(text);
    }).length;
}

function looksMarkdown(text, code) {
    var s = String(text || "").slice(0, PROBE);
    if (NEVER.test(s))
        return false;
    var fenced = FENCED.test(s) ? 1 : 0;
    var prose = s.replace(FENCES, "");
    var strong = fenced + hits(STRONG, prose);
    var weak = hits(WEAK, prose);
    if (code)
        return fenced > 0 && prose.trim() !== "" || strong > 0 && strong + weak > 1;
    return strong > 0 || weak > 1 || WEAK[1].test(prose) || WEAK[2].test(prose);
}

var PROSE = /<(?:h[1-6]|p|li|blockquote)>/;

var seen = Object.create(null);

function formOf(entry) {
    if (!entry || entry.file || (entry.paths || []).length)
        return "";
    if (entry.html && (entry.kind !== "code" || PROSE.test(entry.html)))
        return "html";
    if (entry.kind !== "text" && entry.kind !== "code")
        return "";
    if (!(entry.id in seen))
        seen[entry.id] = looksMarkdown(entry.text, entry.kind === "code");
    return seen[entry.id] ? "markdown" : "";
}

var LINE_END = /^ {0,3}(?:#{1,6} |[-*_=]{3,}[ \t]*$|\|)|\|[ \t]*$|^\s*$|(?: {2}|\\)$/;

function keepBreaks(text) {
    var fence = "";
    return String(text || "").split("\n").map(function (line, i, lines) {
        var mark = /^\s*(`{3,}|~{3,})/.exec(line);
        if (mark && (!fence || mark[1].indexOf(fence) === 0)) {
            fence = fence ? "" : mark[1];
            return line;
        }
        if (fence || line.length >= 60 || LINE_END.test(line) || i + 1 >= lines.length || LINE_END.test(lines[i + 1]) || /^\s*(?:`{3,}|~{3,})/.test(lines[i + 1]))
            return line;
        return line + "  ";
    }).join("\n");
}

var ITEM = /^\s*(?:[-*+]|\d{1,9}[.)]) |^(?: {2,}|\t)\S/;

function spaced(text) {
    var fence = "";
    var out = [];
    var last = "";
    String(text || "").trim().split("\n").forEach(function (line, i, lines) {
        var mark = /^\s*(`{3,}|~{3,})/.exec(line);
        if (mark && (!fence || mark[1].indexOf(fence) === 0))
            fence = fence ? "" : mark[1];
        out.push(line);
        if (line.trim() !== "") {
            last = line;
            return;
        }
        var next = lines[i + 1] || "";
        if (!fence && next.trim() !== "" && !(ITEM.test(last) && ITEM.test(next)))
            out.push("&nbsp;", "");
    });
    return out.join("\n");
}

function titleOf(label) {
    return String(label || "").replace(/^\s*(?:#{1,6}|>|[-*+])\s+/, "").replace(/\*\*([^*]+)\*\*/g, "$1").replace(/`([^`]+)`/g, "$1").replace(/\[([^\]]+)\]\([^)\s]+\)/g, "$1");
}

function styled(html, look) {
    return "<style>" + [
        "h1 { font-size: " + Math.round(look.size * 1.4) + "px; }",
        "h2 { font-size: " + Math.round(look.size * 1.2) + "px; }",
        "h3, h4, h5, h6 { font-size: " + look.size + "px; }",
        "a { color: " + look.link + "; }",
        "code { color: " + look.code + "; }",
        "pre { color: " + look.code + "; }",
        "table { border-collapse: collapse; border-color: " + look.line + "; margin-top: " + look.gap + "px; margin-bottom: " + look.gap + "px; }"
    ].join(" ") + "</style>" + String(html || "").replace(/<table>/g, '<table border="1" cellspacing="0" cellpadding="6">');
}
