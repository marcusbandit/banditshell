const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");

const SETTINGS = path.resolve(__dirname, "../modules/settings");

function lib(file, names, deps) {
    const src = fs.readFileSync(path.join(SETTINGS, file), "utf8").replace(/^\.(pragma|import) .*$/mg, "");
    return new Function(...Object.keys(deps), `${src}\nreturn { ${names.join(", ")} };`)(...Object.values(deps));
}

const Catalogue = lib("catalogue.js", ["ROWS", "ROW_BY_KEY", "PAGES", "PAGE_BY_ID", "labelOf", "pageOf"], {});
const Places = lib("places.js", ["PLACES", "refOf"], { Catalogue });

function sourceOf(place) {
    const pages = path.join(SETTINGS, "window/pages");
    const name = `${place.id.charAt(0).toUpperCase()}${place.id.slice(1)}`;
    const parts = path.join(pages, place.id);
    const files = [path.join(pages, `${name}Page.qml`)].concat(fs.existsSync(parts) ? fs.readdirSync(parts).filter(f => /\.(qml|js)$/.test(f)).map(f => path.join(parts, f)) : []);
    return files.map(f => fs.readFileSync(f, "utf8")).join("\n");
}

for (const place of Places.PLACES)
    test(`the ${place.name} page shows every setting it owns`, () => {
        const text = sourceOf(place);
        if (/\bPlaceRows \{/.test(text))
            return;
        const says = word => text.includes(`"${word}"`);
        const lost = [];
        const look = rows => rows.forEach(row => {
            const ref = Places.refOf(row);
            if (ref && !says(ref) && !says(ref.replace(/^k:/, "")) && !says(ref.replace(/:0$/, "")))
                lost.push(ref);
        });
        look(place.rows);
        for (const section of place.sections)
            if (!text.includes(`named: "${section.title}"`))
                look(section.rows);
        assert.deepStrictEqual(lost, []);
    });
