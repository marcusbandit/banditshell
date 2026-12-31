const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { spawnSync } = require("node:child_process");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "services/rich-text.js"), "utf8").replace(/^\.pragma .*$/m, "");
const Rich = new Function(`${src}\nreturn { looksMarkdown, formOf, keepBreaks, spaced, titleOf };`)();

function clean(html) {
    const out = spawnSync("python3", [path.join(ROOT, "scripts/rich-text.py")], { input: html, encoding: "utf8" });
    assert.strictEqual(out.status, 0, out.stderr);
    return out.stdout;
}

test.describe("copied HTML", () => {
    test.it("keeps headings, lists, bold and links", () => {
        assert.strictEqual(clean('<meta charset="utf-8"><h2 class="x">Plan</h2><p>Water <strong>plants</strong> <a href="https://example.com/?a=1&b=2">site</a></p><ul><li>one<li>two</ul>'), '<h2>Plan</h2><p>Water <b>plants</b> <a href="https://example.com/?a=1&amp;b=2">site</a></p><ul><li>one</li><li>two</li></ul>');
    });

    test.it("lets nothing through that could load a file, call home or run", () => {
        const made = clean('<b>hi</b><img src="https://example.com/spy.png"><script>steal()</script><style>b{background:url(file:///etc/passwd)}</style><a href="javascript:alert(1)">x</a><a href="file:///etc/passwd">y</a><p style="background:url(https://example.com)">z</p><b onclick="x()">&lt;img src=q&gt;</b>');
        assert.strictEqual(made, "<b>hi</b>xy<p>z</p><b>&lt;img src=q&gt;</b>");
    });

    test.it("says nothing for a copy with no formatting", () => {
        assert.strictEqual(clean("<div><span style=\"color:red\">plain</span><br>words</div>"), "");
    });

    test.it("leaves code from an editor to the code view", () => {
        assert.strictEqual(clean("<div style=\"font-family: 'Fira Code', monospace;white-space: pre;\"><span style=\"font-weight: bold\">def</span> x</div>"), "");
        assert.strictEqual(clean("<pre><code><b>def</b> x</code></pre>"), "");
    });

    test.it("reads bold set by style, and ignores the wrapper Google Docs calls bold", () => {
        assert.strictEqual(clean('<b style="font-weight:normal;"><span style="font-weight:700">loud</span> quiet</b>'), "<b>loud</b> quiet");
    });
});

test.describe("copied HTML as it was laid out", () => {
    test.it("keeps the line breaks a page asked to keep", () => {
        for (const style of ["white-space: pre-wrap", "white-space:pre-line", "white-space-collapse: preserve"])
            assert.strictEqual(clean(`<span style="${style}"><b>Hi</b> team\nline two</span>`), "<b>Hi</b> team<br>line two");
        assert.strictEqual(clean('<div style="white-space: pre-wrap"><p style="white-space: normal"><b>a</b>\nb</p></div>'), "<div><p><b>a</b>\nb</p></div>");
        assert.strictEqual(clean('<div style="white-space: pre-wrap"><ul>\n<li>a</li>\n</ul></div>'), "<div><ul>\n<li>a</li>\n</ul></div>");
    });

    test.it("is left out whole when it is too big, never cut short", () => {
        assert.strictEqual(clean(`<b>hi</b><p style="color:${"x".repeat(1048576)}">end</p>`), "");
        assert.strictEqual(clean(`<b>${"x".repeat(40000)}</b>`), "");
        assert.strictEqual(clean(`<table>${"<tr><td>1</td></tr>".repeat(401)}</table>`), "");
    });
});

test.describe("copied Markdown", () => {
    test.it("is seen by its syntax", () => {
        for (const text of ["# Title\n\n- one\n- two", "Some **bold** words", "see [the site](https://example.com)", "a | b\n--- | ---\n1 | 2", "1. first\n2. second", "run this:\n```sh\nls\n```"])
            assert.strictEqual(Rich.looksMarkdown(text, false), true, text);
    });

    test.it("is not seen in plain words or in code", () => {
        for (const text of ["Remember to water the plants - before the weekend", "2 * 3 * 4", "# just one line"])
            assert.strictEqual(Rich.looksMarkdown(text, false), false, text);
        for (const text of ["#!/bin/sh\n# say\n- x\n- y\n`ls`", "# set up\nx = a ** b ** c\n# done\nprint(x)", "def f(*args, **kw):\n    return g(*args, **kw)", "/** adds */\nfunction add(a, b) { return a + b; }", "<div>\n**x** [a](https://example.com)\n</div>"])
            assert.strictEqual(Rich.looksMarkdown(text, true), false, text);
    });

    test.it("keeps short lines apart but lets wrapped paragraphs flow", () => {
        const long = "x".repeat(70);
        assert.strictEqual(Rich.keepBreaks("one\ntwo\n\n" + long + "\nend"), "one  \ntwo\n\n" + long + "\nend");
        assert.strictEqual(Rich.keepBreaks("```\na\nb\n```\nc"), "```\na\nb\n```\nc");
    });
});

test("blocks keep the gap they had, and list items stay together", () => {
    assert.strictEqual(Rich.spaced("one\n\ntwo\n\n- a\n\n- b\n"), "one\n\n&nbsp;\n\ntwo\n\n&nbsp;\n\n- a\n\n- b");
    assert.strictEqual(Rich.spaced("```\na\n\nb\n```"), "```\na\n\nb\n```");
});

test("a title drops its Markdown marks", () => {
    assert.strictEqual(Rich.titleOf("## The **big** [plan](https://example.com) for `x`"), "The big plan for x");
    assert.strictEqual(Rich.titleOf("2 * 3"), "2 * 3");
});

test("only text is ever rich, and stored HTML wins", () => {
    assert.strictEqual(Rich.formOf({ id: "1", kind: "text", text: "x", html: "<b>x</b>" }), "html");
    assert.strictEqual(Rich.formOf({ id: "5", kind: "code", text: "let x = 1;", html: "<table><tr><td>let x = 1;</td></tr></table>" }), "");
    assert.strictEqual(Rich.formOf({ id: "6", kind: "code", text: "Run\nlet x = 1;", html: "<p>Run</p><code>let x = 1;</code>" }), "html");
    assert.strictEqual(Rich.formOf({ id: "2", kind: "text", text: "**x**" }), "markdown");
    assert.strictEqual(Rich.formOf({ id: "3", kind: "image", text: "**x**", file: "/a.png" }), "");
    assert.strictEqual(Rich.formOf({ id: "4", kind: "json", text: "[\"**x**\"]" }), "");
});
