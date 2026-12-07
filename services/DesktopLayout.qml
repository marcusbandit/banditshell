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

    function save(): void {
        if (!root.loaded || !root.keep)
            return;
        store.setText(JSON.stringify({
            places: root.places,
            sizes: root.sizes,
            clears: root.clears,
            opens: root.opens,
            options: root.options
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
