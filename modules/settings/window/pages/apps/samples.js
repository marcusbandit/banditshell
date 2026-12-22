.pragma library

const ITEMS = [
    { name: "Music", icon: "folder", kind: "", size: 0, weight: "4 items", age: 9, day: "9 Dec" },
    { name: "Photos", icon: "folder", kind: "", size: 0, weight: "12 items", age: 2, day: "16 Dec" },
    { name: ".config", icon: "folder", kind: "", size: 0, weight: "31 items", age: 30, day: "18 Nov" },
    { name: "beach.jpg", icon: "image", kind: "jpg", size: 2400, weight: "2.4 MB", age: 40, day: "8 Nov" },
    { name: "film.mp4", icon: "movie", kind: "mp4", size: 91000, weight: "91 MB", age: 1, day: "17 Dec" },
    { name: "notes.md", icon: "description", kind: "md", size: 3, weight: "3 KB", age: 0, day: "18 Dec" },
    { name: "song.flac", icon: "music_note", kind: "flac", size: 28000, weight: "28 MB", age: 12, day: "6 Dec" }
];

const LINES = [
    [[2, 8], [4, 14], [7, 6]],
    [[7, 22]],
    [[7, 12], [3, 9]],
    [[7, 30]],
    [[2, 8], [4, 14], [5, 10]],
    [[1, 7], [7, 18]],
    [[7, 26]],
    [[6, 10], [7, 8]]
];

function lineAt(index) {
    return LINES[index % LINES.length];
}

function ordered(sort, reversed, hidden) {
    const by = {
        name: (a, b) => a.name.replace(".", "").toLowerCase() < b.name.replace(".", "").toLowerCase() ? -1 : 1,
        mtime: (a, b) => a.age - b.age,
        size: (a, b) => b.size - a.size,
        kind: (a, b) => a.kind < b.kind ? -1 : a.kind > b.kind ? 1 : 0
    };
    const compare = by[sort] || by.name;
    const list = ITEMS.filter(i => hidden || i.name[0] !== ".").sort((a, b) => (reversed ? -1 : 1) * compare(a, b));
    const folder = i => i.icon === "folder";
    return list.filter(folder).concat(list.filter(i => !folder(i)));
}
