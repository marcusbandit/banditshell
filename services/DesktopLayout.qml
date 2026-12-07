pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "widget-options.js" as Options

Singleton {
    id: root

    readonly property string path: `${Config.stateDir}/desktop-widgets.json`

    property bool loaded: false
    property bool keep: true
    property var places: ({})
    property var sizes: ({})
    property var clears: ({})
    property var opens: ({})
    property var options: ({})
    property var spans: ({})
    property var blanks: []
    property var blankSizes: ({})

    property var shifts: ({})

    function homeOf(output: string, key: string): var {
        return root.places[output]?.[key] ?? null;
    }

    function shiftOf(output: string, key: string): var {
        return root.shifts[output]?.[key] ?? null;
    }

    function displace(output: string, moved: var): void {
        const next = {};
        for (const key of Object.keys(moved).sort())
            next[key] = {
                side: moved[key].side,
                edge: moved[key].edge,
                x: Math.round(moved[key].x),
                y: Math.round(moved[key].y)
            };
        if (JSON.stringify(next) === JSON.stringify(root.shifts[output] ?? {}))
            return;
        root.shifts = Object.assign({}, root.shifts, {
            [output]: next
        });
    }

    function unshift(output: string, key: string): void {
        if (!root.shifts[output]?.[key])
            return;
        const screen = Object.assign({}, root.shifts[output]);
        delete screen[key];
        root.shifts = Object.assign({}, root.shifts, {
            [output]: screen
        });
    }

    function place(output: string, key: string, where: var): void {
        root.unshift(output, key);
        const screen = Object.assign({}, root.places[output] ?? {});
        screen[key] = {
            side: where.side,
            edge: where.edge,
            x: Math.round(where.x),
            y: Math.round(where.y)
        };
        root.places = Object.assign({}, root.places, {
            [output]: screen
        });
        root.save();
    }

    function forget(output: string, key: string): void {
        if (!root.places[output]?.[key])
            return;
        const screen = Object.assign({}, root.places[output]);
        delete screen[key];
        root.places = Object.assign({}, root.places, {
            [output]: screen
        });
        root.save();
    }

    function sizeOf(key: string, fallback: string): string {
        return root.sizes[key] ?? fallback;
    }

    function resize(key: string, size: string): void {
        if (root.sizes[key] === size)
            return;
        root.sizes = Object.assign({}, root.sizes, {
            [key]: size
        });
        root.save();
    }

    function spanOf(key: string): var {
        const s = root.spans[key];
        return s && s.cols > 0 && s.rows > 0 ? s : null;
    }

    function setSpan(key: string, cols: int, rows: int): void {
        const cur = root.spans[key];
        if (cur && cur.cols === cols && cur.rows === rows)
            return;
        root.spans = Object.assign({}, root.spans, {
            [key]: {
                cols: Math.max(1, Math.round(cols)),
                rows: Math.max(1, Math.round(rows))
            }
        });
        root.save();
    }

    function clearSpan(key: string): void {
        if (!root.spans[key])
            return;
        const next = Object.assign({}, root.spans);
        delete next[key];
        root.spans = next;
        root.save();
    }

    function opensOf(key: string): string {
        return root.opens[key] ?? "large";
    }

    function setOpens(key: string, size: string): void {
        if (root.opens[key] === size)
            return;
        root.opens = Object.assign({}, root.opens, {
            [key]: size
        });
        root.save();
    }

    function clearOf(key: string, fallback: bool): bool {
        return root.clears[key] ?? fallback;
    }

    function setClear(key: string, clear: bool): void {
        if (root.clears[key] === clear)
            return;
        root.clears = Object.assign({}, root.clears, {
            [key]: clear
        });
        root.save();
    }

    function optionsOf(key: string): var {
        return root.options[key] ?? ({});
    }

    function setOption(key: string, name: string, value: var): void {
        if (root.options[key]?.[name] === value)
            return;
        root.options = Options.withOption(root.options, key, name, value);
        root.save();
    }

    function blankSizeOf(key: string): var {
        const s = root.blankSizes[key];
        return {
            cols: Math.max(2, Math.min(48, Math.round(Number(s?.cols) || 15))),
            rows: Math.max(1, Math.min(32, Math.round(Number(s?.rows) || 3)))
        };
    }

    function nextBlankKey(): string {
        let n = 1;
        while (root.blanks.indexOf(`blank-${n}`) >= 0)
            n += 1;
        return `blank-${n}`;
    }

    function createBlank(output: string, where: var, cols: int, rows: int): string {
        const key = root.nextBlankKey();
        const c = Math.max(2, Math.min(48, Math.round(cols || 15)));
        const r = Math.max(1, Math.min(32, Math.round(rows || 3)));
        root.blankSizes = Object.assign({}, root.blankSizes, {
            [key]: {
                cols: c,
                rows: r
            }
        });
        root.blanks = root.blanks.concat([key]);
        if (output && where)
            root.place(output, key, where);
        else
            root.save();
        return key;
    }

    function resizeBlank(key: string, cols: int, rows: int): void {
        const c = Math.max(2, Math.min(48, Math.round(cols)));
        const r = Math.max(1, Math.min(32, Math.round(rows)));
        const cur = root.blankSizes[key];
        if (cur && cur.cols === c && cur.rows === r)
            return;
        root.blankSizes = Object.assign({}, root.blankSizes, {
            [key]: {
                cols: c,
                rows: r
            }
        });
        root.save();
    }

    function removeBlank(key: string): void {
        if (root.blanks.indexOf(key) < 0)
            return;
        root.blanks = root.blanks.filter(k => k !== key);
        const bs = Object.assign({}, root.blankSizes);
        delete bs[key];
        root.blankSizes = bs;
        const places = Object.assign({}, root.places);
        for (const out of Object.keys(places)) {
            if (places[out]?.[key]) {
                const screen = Object.assign({}, places[out]);
                delete screen[key];
                places[out] = screen;
            }
        }
        root.places = places;
        const shifts = Object.assign({}, root.shifts);
        for (const out of Object.keys(shifts)) {
            if (shifts[out]?.[key]) {
                const screen = Object.assign({}, shifts[out]);
                delete screen[key];
                shifts[out] = screen;
            }
        }
        root.shifts = shifts;
        const clears = Object.assign({}, root.clears);
        delete clears[key];
        root.clears = clears;
        const opens = Object.assign({}, root.opens);
        delete opens[key];
        root.opens = opens;
        const opts = Object.assign({}, root.options);
        delete opts[key];
        root.options = opts;
        root.save();
    }

    function save(): void {
        if (!root.loaded || !root.keep)
            return;
        store.setText(JSON.stringify({
            places: root.places,
            sizes: root.sizes,
            clears: root.clears,
            opens: root.opens,
            options: root.options,
            spans: root.spans,
            blanks: root.blanks.map(key => {
                const s = root.blankSizeOf(key);
                return {
                    key: key,
                    cols: s.cols,
                    rows: s.rows
                };
            })
        }, null, 4) + "\n");
    }

    function adopt(disk: var): void {
        if (root.loaded)
            return;
        const clean = value => value !== null && typeof value === "object" && !Array.isArray(value) ? value : {};
        root.places = clean(disk?.places);
        root.sizes = clean(disk?.sizes);
        root.clears = clean(disk?.clears);
        root.opens = clean(disk?.opens);
        root.options = Options.cleanStore(disk?.options);
        const spans = {};
        for (const [key, s] of Object.entries(clean(disk?.spans)))
            if (Number(s?.cols) >= 1 && Number(s?.rows) >= 1)
                spans[key] = {
                    cols: Math.round(Number(s.cols)),
                    rows: Math.round(Number(s.rows))
                };
        root.spans = spans;
        const keys = [];
        const sizes = {};
        if (Array.isArray(disk?.blanks)) {
            for (const b of disk.blanks) {
                const key = typeof b === "string" ? b : b?.key;
                if (typeof key !== "string" || !key || keys.indexOf(key) >= 0)
                    continue;
                keys.push(key);
                sizes[key] = {
                    cols: Math.max(2, Math.min(48, Math.round(Number(b?.cols) || 15))),
                    rows: Math.max(1, Math.min(32, Math.round(Number(b?.rows) || 3)))
                };
            }
        }
        root.blankSizes = sizes;
        root.blanks = keys;
        root.loaded = true;
    }

    FileView {
        id: store

        path: root.path
        printErrors: false

        onLoaded: {
            let disk = null;
            try {
                disk = JSON.parse(text());
            } catch (e) {
                console.warn(`DesktopLayout: ${root.path} is not valid JSON; widgets keep their places only until a restart.`, e);
                root.keep = false;
            }
            root.adopt(disk);
        }

        onLoadFailed: err => {
            if (err !== FileViewError.FileNotFound) {
                console.warn(`DesktopLayout: could not read ${root.path} (${err}); widget places will not be kept.`);
                root.keep = false;
            }
            root.adopt(null);
        }
    }
}
