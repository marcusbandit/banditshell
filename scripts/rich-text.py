#!/usr/bin/env python3
import html
import re
import sys
from html.parser import HTMLParser

LIMIT = 200000

DROP = {"script", "style", "head", "title", "template", "noscript", "svg", "iframe", "object", "canvas",
        "audio", "video", "select", "textarea", "button"}
VOID = {"br", "hr", "img", "input", "meta", "link", "wbr", "col", "source", "area", "base", "embed", "track"}
SAME = {"strong": "b", "em": "i", "cite": "i", "dfn": "i", "var": "i", "ins": "u", "del": "s", "strike": "s",
        "kbd": "code", "samp": "code", "tt": "code"}
KEEP = {"b", "i", "u", "s", "code", "sub", "sup", "h1", "h2", "h3", "h4", "h5", "h6", "p", "ul", "ol", "li",
        "blockquote", "pre", "table", "tr", "td", "th"}
BLOCK = {"div", "section", "article", "main", "header", "footer", "aside", "nav", "figure", "figcaption",
         "address", "dl", "dt", "dd", "details", "summary"}
FORMAT = KEEP - {"p", "pre", "tr", "td", "th"} | {"a"}
SAFE_LINK = re.compile(r"^(https?://|mailto:)", re.I)
MONO = re.compile(r"font-family\s*:[^;]*(mono|consolas|menlo|courier|code)", re.I)
PRE = re.compile(r"white-space\s*:\s*pre\b(?!-)", re.I)


def styles(style):
    found = []
    weight = re.search(r"font-weight\s*:\s*(\w+)", style, re.I)
    if weight:
        value = weight.group(1).lower()
        if value in ("bold", "bolder") or value.isdigit() and int(value) >= 600:
            found.append("b")
    if re.search(r"font-style\s*:\s*(italic|oblique)", style, re.I):
        found.append("i")
    line = re.search(r"text-decoration(?:-line)?\s*:\s*([^;]*)", style, re.I)
    if line:
        if "underline" in line.group(1):
            found.append("u")
        if "line-through" in line.group(1):
            found.append("s")
    return found


class Cleaner(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.parts = []
        self.open = []
        self.dropping = []
        self.rich = False

    def inside(self, tag):
        return any(tag in made for _, made in self.open)

    def start(self, tag, attributes=""):
        self.parts.append(f"<{tag}{attributes}>")
        if tag in FORMAT and not self.inside("pre"):
            self.rich = True

    def handle_starttag(self, tag, attrs):
        if self.dropping:
            if tag in DROP:
                self.dropping.append(tag)
            return
        if tag in DROP:
            self.dropping.append(tag)
            return
        if tag in VOID:
            if tag in ("br", "hr"):
                self.parts.append(f"<{tag}>")
            return
        if tag in ("li", "p", "tr", "td", "th") and self.open and self.open[-1][0] == tag:
            self.close_last()
        given = {name: value or "" for name, value in attrs}
        style = given.get("style", "")
        name = SAME.get(tag, tag)
        made = []
        if name == "b" and re.search(r"font-weight\s*:\s*(normal|400)", style, re.I):
            pass
        elif name == "a":
            href = given.get("href", "").strip()
            if SAFE_LINK.match(href):
                self.start("a", f' href="{html.escape(href, quote=True)}"')
                made.append("a")
        elif name in ("td", "th"):
            spans = "".join(f' {key}="{int(given[key])}"' for key in ("colspan", "rowspan")
                            if re.fullmatch(r"[1-9]\d?", given.get(key, "")))
            self.start(name, spans)
            made.append(name)
        elif name in KEEP:
            self.start(name)
            made.append(name)
        elif PRE.search(style) and MONO.search(style):
            self.start("pre")
            made.append("pre")
        elif name in BLOCK:
            self.start("div")
            made.append("div")
        elif name == "span":
            for extra in styles(style):
                self.start(extra)
                made.append(extra)
        self.open.append((tag, made))

    def close_last(self):
        _, made = self.open.pop()
        for tag in reversed(made):
            self.parts.append(f"</{tag}>")

    def handle_endtag(self, tag):
        if self.dropping:
            if tag in self.dropping:
                while self.dropping.pop() != tag:
                    pass
            return
        if all(tag != name for name, _ in self.open):
            return
        while self.open[-1][0] != tag:
            self.close_last()
        self.close_last()

    def handle_data(self, data):
        if not self.dropping:
            self.parts.append(html.escape(data, quote=False))

    def result(self):
        while self.open:
            self.close_last()
        return "".join(self.parts).strip() if self.rich else ""


def clean(source):
    cleaner = Cleaner()
    cleaner.feed(source)
    cleaner.close()
    made = cleaner.result()
    return made if len(made) <= LIMIT else ""


if __name__ == "__main__":
    raw = sys.stdin.buffer.read()
    wide = raw[:2] in (b"\xff\xfe", b"\xfe\xff")
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stdout.write(clean(raw.decode("utf-16" if wide else "utf-8", "replace").replace("\x00", "")))
