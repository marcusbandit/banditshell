.pragma library

const TRAVEL = 280;
const CARD = 0.4;
const NAMES = ["a", "b", "c", "d", "e"];

const LAYOUTS = {
    dwindle: [
        { a: [0, 0, 1, 1] },
        { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 1] },
        { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 0.5], c: [0.5, 0.5, 0.5, 0.5] },
        { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 0.5], c: [0.5, 0.5, 0.25, 0.5], d: [0.75, 0.5, 0.25, 0.5] }
    ],
    master: [
        { a: [0, 0, 1, 1] },
        { a: [0, 0, 0.58, 1], b: [0.58, 0, 0.42, 1] },
        { a: [0, 0, 0.58, 1], b: [0.58, 0, 0.42, 0.5], c: [0.58, 0.5, 0.42, 0.5] },
        { a: [0, 0, 0.58, 1], b: [0.58, 0, 0.42, 1 / 3], c: [0.58, 1 / 3, 0.42, 1 / 3], d: [0.58, 2 / 3, 0.42, 1 / 3] }
    ],
    scrolling: [
        { a: [0, 0, 0.46, 1], b: [0.46, 0, 0.46, 1], c: [0.92, 0, 0.46, 1], d: [1.38, 0, 0.46, 1] },
        { a: [-0.46, 0, 0.46, 1], b: [0, 0, 0.46, 1], c: [0.46, 0, 0.46, 1], d: [0.92, 0, 0.46, 1] },
        { a: [-0.84, 0, 0.46, 1], b: [-0.38, 0, 0.46, 1], c: [0.08, 0, 0.46, 1], d: [0.54, 0, 0.46, 1] },
        { a: [-0.19, 0, 0.46, 1], b: [0.27, 0, 0.46, 1], c: [0.73, 0, 0.46, 1], d: [1.19, 0, 0.46, 1] }
    ],
    hy3: [
        { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 1] },
        { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 0.5], c: [0.5, 0.5, 0.5, 0.5] },
        { a: [0, 0, 0.5, 1], b: [0.5, 0.12, 0.5, 0.88], tabs: [0.5, 0, 0.5, 0.12, 0] },
        { a: [0, 0, 0.5, 1], c: [0.5, 0.12, 0.5, 0.88], tabs: [0.5, 0, 0.5, 0.12, 1] }
    ],
    custom: [
        { a: [0.25, 0, 0.5, 1], b: [0, 0, 0.25, 1], c: [0.75, 0, 0.25, 1] },
        { a: [0.25, 0, 0.5, 0.68], b: [0, 0, 0.25, 1], c: [0.75, 0, 0.25, 1], d: [0.25, 0.68, 0.5, 0.32] },
        { a: [0.25, 0, 0.5, 0.68], b: [0, 0, 0.25, 0.5], c: [0.75, 0, 0.25, 1], d: [0.25, 0.68, 0.5, 0.32], e: [0, 0.5, 0.25, 0.5] }
    ]
};

const HALVES = { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 0.5], c: [0.5, 0.5, 0.5, 0.5] };
const THIRDS = { a: [0, 0, 1 / 3, 1], b: [1 / 3, 0, 1 / 3, 1], c: [2 / 3, 0, 1 / 3, 1] };

function step(at, tiles, more) {
    return Object.assign({ at, tiles, front: "", card: null, view: 0, menu: false, shelf: false, full: "", hand: null }, more);
}

function scene(name, options) {
    const o = options || {};
    switch (name) {
    case "lift":
        return o.on ? {
            length: 3200,
            steps: [
                step(0, HALVES, { hand: [0.75, 1.02], front: "c" }),
                step(500, HALVES, { hand: [0.7, 0.62], front: "c", card: [0.7, 0.46] }),
                step(1500, HALVES, { hand: [0.3, 0.6], front: "c", card: [0.3, 0.44] })
            ]
        } : {
            length: 2000,
            steps: [
                step(0, HALVES, { hand: [0.75, 1.02], front: "c" }),
                step(500, HALVES, { hand: [0.7, 0.62], front: "c" })
            ]
        };
    case "drop": {
        const after = o.mode === "swap" ? { a: THIRDS.c, b: THIRDS.b, c: THIRDS.a } : { a: THIRDS.b, b: THIRDS.c, c: THIRDS.a };
        return {
            length: 3600,
            steps: [
                step(0, THIRDS, { front: "c", hand: [5 / 6, 0.7] }),
                step(500, THIRDS, { front: "c", hand: [5 / 6, 0.6], card: [5 / 6, 0.42] }),
                step(1100, THIRDS, { front: "c", hand: [1 / 6, 0.6], card: [1 / 6, 0.42] }),
                step(1900, after, { front: "c", hand: [1 / 6, 0.6] })
            ]
        };
    }
    case "send": {
        const full = { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 1], d: [0, 0, 1, 1, 1] };
        const sent = { a: [0, 0, 1, 1], d: [0, 0, 0.5, 1, 1], b: [0.5, 0, 0.5, 1, 1] };
        return {
            length: 4000,
            steps: [
                step(0, full, { front: "b", hand: [0.75, 0.7] }),
                step(500, full, { front: "b", shelf: true, hand: [0.75, 0.6], card: [0.75, 0.42] }),
                step(1100, full, { front: "b", shelf: true, hand: [0.5, 0.14], card: [0.5, 0.1, 0.16] }),
                step(1900, sent, { front: o.follow ? "b" : "a", view: o.follow ? 1 : 0 })
            ]
        };
    }
    case "slide": {
        const both = { a: [0, 0, 0.5, 1], b: [0.5, 0, 0.5, 1], c: [0, 0, 0.62, 1, 1], d: [0.62, 0, 0.38, 1, 1] };
        const over = o.slide || 0;
        return {
            length: 4400,
            steps: [
                step(0, both, { front: "a" }),
                step(500, both, { front: "c", view: 1, over }),
                step(1600, both, { front: "a", view: 0, over }),
                step(2700, both, { front: "c", view: 1, over })
            ]
        };
    }
    case "full":
        return {
            length: 2600,
            steps: [
                step(0, HALVES, { front: "a" }),
                step(500, HALVES, { front: "a", full: "a" })
            ]
        };
    case "menu":
        return { length: 1200, steps: [step(0, HALVES, { front: "a", menu: true })] };
    case "pace":
        return {
            length: 4800,
            steps: [0, 1, 2, 3, 4].map(i => step(i * 960, HALVES, { front: "a", menu: i % 2 === 0 }))
        };
    }
    const kept = LAYOUTS[o.layout] || LAYOUTS.dwindle;
    return {
        length: 1200 * kept.length,
        steps: kept.map((tiles, i) => step(i ? 200 + (i - 1) * 1100 : 0, tiles, { front: o.layout === "scrolling" ? NAMES[Math.min(i + (i === 3 ? -2 : 0), 3)] : tiles.tabs ? (tiles.b ? "b" : "c") : NAMES[i % 3] }))
    };
}

function eased(x) {
    const k = Math.max(0, Math.min(1, x));
    return 1 - Math.pow(1 - k, 3);
}

function mix(a, b, k) {
    return a + (b - a) * k;
}

function rectOf(tile) {
    return { x: tile[0], y: tile[1], w: tile[2], h: tile[3], view: tile[4] || 0 };
}

function cardOf(state, name) {
    return state.card && state.front === name ? state.card : null;
}

function blend(was, now, k) {
    return {
        x: mix(was.x, now.x, k),
        y: mix(was.y, now.y, k),
        w: mix(was.w, now.w, k),
        h: mix(was.h, now.h, k),
        view: mix(was.view, now.view, k)
    };
}

function tileAt(was, now, name, k) {
    const a = was.tiles[name];
    const b = now.tiles[name];
    const from = a ? rectOf(a) : null;
    const to = b ? rectOf(b) : null;
    const rect = from && to ? blend(from, to, k) : to || from;
    const cardFrom = cardOf(was, name);
    const cardTo = cardOf(now, name);
    const held = mix(cardFrom ? 1 : 0, cardTo ? 1 : 0, k);
    const at = cardFrom && cardTo ? [0, 1, 2].map(i => mix(cardFrom[i] ?? CARD, cardTo[i] ?? CARD, k)) : (cardTo || cardFrom || [0, 0]);
    const seen = from && to ? 1 : to ? k : 1 - k;
    return Object.assign(rect, {
        name,
        held,
        atX: at[0],
        atY: at[1],
        small: at[2] ?? CARD,
        seen,
        grown: 0.8 + 0.2 * seen,
        full: mix(was.full === name ? 1 : 0, now.full === name ? 1 : 0, k),
        front: now.front === name,
        there: true
    });
}

const GONE = { x: 0, y: 0, w: 0, h: 0, view: 0, held: 0, atX: 0, atY: 0, small: CARD, seen: 0, grown: 1, full: 0, front: false, there: false };

function moment(plan, ms) {
    const steps = plan.steps;
    let i = 0;
    while (i + 1 < steps.length && ms >= steps[i + 1].at)
        i++;
    const now = steps[i];
    const was = steps[Math.max(0, i - 1)];
    const over = now.over === undefined ? TRAVEL : now.over;
    const k = i === 0 || over <= 0 ? 1 : eased((ms - now.at) / over);
    const tiles = {};
    for (const name of NAMES)
        tiles[name] = was.tiles[name] || now.tiles[name] ? tileAt(was, now, name, k) : GONE;
    const tabs = now.tiles.tabs || was.tiles.tabs;
    return {
        tiles,
        tabs: tabs ? { x: tabs[0], y: tabs[1], w: tabs[2], h: tabs[3], on: mix((was.tiles.tabs || tabs)[4], (now.tiles.tabs || tabs)[4], k), seen: mix(was.tiles.tabs ? 1 : 0, now.tiles.tabs ? 1 : 0, k) } : null,
        view: mix(was.view, now.view, k),
        menu: now.menu,
        shelf: mix(was.shelf ? 1 : 0, now.shelf ? 1 : 0, k),
        full: mix(was.full ? 1 : 0, now.full ? 1 : 0, k),
        hand: now.hand ? { x: mix((was.hand || now.hand)[0], now.hand[0], k), y: mix((was.hand || now.hand)[1], now.hand[1], k), seen: was.hand ? 1 : k } : was.hand ? { x: was.hand[0], y: was.hand[1], seen: 1 - k } : { x: 0, y: 0, seen: 0 }
    };
}

function insets(tile, area, gap) {
    const side = share => Math.max(0, Math.min(gap, share));
    return {
        left: tile.x < 0 ? gap : side(tile.x * area.w),
        top: side(tile.y * area.h),
        right: tile.x + tile.w > 1.001 ? gap : side((1 - tile.x - tile.w) * area.w),
        bottom: side((1 - tile.y - tile.h) * area.h)
    };
}

function placed(tile, state, area, screen, gap) {
    const inset = insets(tile, area, gap);
    const down = (tile.view - state.view) * screen.h;
    const own = {
        x: area.x + tile.x * area.w + inset.left,
        y: area.y + tile.y * area.h + inset.top + down,
        w: tile.w * area.w - inset.left - inset.right,
        h: tile.h * area.h - inset.top - inset.bottom
    };
    const full = tile.full;
    const out = {
        x: mix(own.x, 0, full),
        y: mix(own.y, 0, full),
        w: Math.max(0, mix(own.w, screen.w, full)),
        h: Math.max(0, mix(own.h, screen.h, full))
    };
    const shrink = mix(1, tile.small, tile.held) * tile.grown;
    const midX = mix(out.x + out.w / 2, area.x + tile.atX * area.w, tile.held);
    const midY = mix(out.y + out.h / 2, area.y + tile.atY * area.h, tile.held);
    return { x: midX - out.w / 2, y: midY - out.h / 2, w: out.w, h: out.h, scale: shrink };
}
