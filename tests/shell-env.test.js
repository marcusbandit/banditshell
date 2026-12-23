const test = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { execFileSync } = require("node:child_process");
const { ROOT, cleanup, directory, stubs, cli } = require("./fixtures/cli-stubs.js");

test.after(cleanup);

const SEEN = ["QT_FFMPEG_DECODING_HW_DEVICE_TYPES", "QT_FFMPEG_ENCODING_HW_DEVICE_TYPES", "QSG_ATLAS_WIDTH", "QSG_ATLAS_HEIGHT", "__EGL_VENDOR_LIBRARY_FILENAMES", "MALLOC_CONF", "BANDITSHELL_SHELL_ENV"];
const ALL = "QSG_ATLAS_WIDTH QSG_ATLAS_HEIGHT __EGL_VENDOR_LIBRARY_FILENAMES QT_FFMPEG_DECODING_HW_DEVICE_TYPES QT_FFMPEG_ENCODING_HW_DEVICE_TYPES MALLOC_CONF QML_IMPORT_PATH QML_DISK_CACHE_PATH";
const BASE_ENV = "QSG_ATLAS_WIDTH QSG_ATLAS_HEIGHT MALLOC_CONF QML_IMPORT_PATH QML_DISK_CACHE_PATH";
const FREED = "background_thread:true,narenas:2,dirty_decay_ms:2000,muzzy_decay_ms:0";

function box({ nvidia, nvcuvid, eglVendor = true, vendors = ["0x10de"] }) {
    const stub = stubs();
    fs.writeFileSync(path.join(stub.dir, "qs"), `#!/bin/sh\necho "qs ${SEEN.map(name => `\${${name}-unset}`).join(" ")}" >>"$STUB_LOG"\n`, { mode: 0o755 });
    const cache = nvcuvid ? "\\tlibnvcuvid.so.1 (libc6,x86-64) => /usr/lib/libnvcuvid.so.1\\n\\tlibnvcuvid.so (libc6,x86-64) => /usr/lib/libnvcuvid.so\\n" : "\\tlibnvcuvid.so.1 (libc6,x86-64) => /usr/lib/libnvcuvid.so.1\\n";
    fs.writeFileSync(path.join(stub.dir, "ldconfig"), `#!/bin/sh\nprintf '${cache}'\n`, { mode: 0o755 });
    const driver = path.join(directory("driver"), "version");
    if (nvidia)
        fs.writeFileSync(driver, "NVRM version: 1.0\n");
    const egl = path.join(directory("egl"), "10_nvidia.json");
    if (eglVendor)
        fs.writeFileSync(egl, "{}\n");
    const drm = directory("drm");
    vendors.forEach((vendor, i) => {
        fs.mkdirSync(path.join(drm, `card${i}`, "device"), { recursive: true });
        fs.writeFileSync(path.join(drm, `card${i}`, "device", "vendor"), `${vendor}\n`);
        fs.mkdirSync(path.join(drm, `card${i}-DP-1`, "device"), { recursive: true });
        fs.writeFileSync(path.join(drm, `card${i}-DP-1`, "device", "vendor"), "0x8086\n");
    });
    return { stub, egl, env: { BANDITSHELL_NVIDIA_DRIVER: driver, BANDITSHELL_NVIDIA_EGL_VENDOR: egl, BANDITSHELL_DRM_DIR: drm } };
}

test("an nvidia box with nvcuvid names the device list Qt would probe, so the probe never runs", () => {
    const { stub, egl, env } = box({ nvidia: true, nvcuvid: true });
    assert.deepStrictEqual(cli(["dev", "run"], { stub, env }).calls, [`qs cuda,vaapi,vdpau,vulkan cuda,vaapi,vdpau,vulkan 1024 1024 ${egl} ${FREED} ${ALL}`]);
});

test("without the nvidia driver, nvcuvid or an nvidia-only display, Qt keeps probing on its own", () => {
    for (const facts of [{ nvidia: false, nvcuvid: true }, { nvidia: true, nvcuvid: true, vendors: ["0x8086", "0x10de"] }, { nvidia: true, nvcuvid: true, vendors: [] }]) {
        const { stub, env } = box(facts);
        assert.deepStrictEqual(cli(["dev", "run"], { stub, env }).calls, [`qs unset unset 1024 1024 unset ${FREED} ${BASE_ENV}`]);
    }
    const { stub, egl, env } = box({ nvidia: true, nvcuvid: false });
    assert.deepStrictEqual(cli(["dev", "run"], { stub, env }).calls, [`qs unset unset 1024 1024 ${egl} ${FREED} QSG_ATLAS_WIDTH QSG_ATLAS_HEIGHT __EGL_VENDOR_LIBRARY_FILENAMES MALLOC_CONF QML_IMPORT_PATH QML_DISK_CACHE_PATH`]);
});

test("a device list, atlas size or allocator setting set by hand is passed on untouched", () => {
    const { stub, env } = box({ nvidia: true, nvcuvid: true });
    const run = cli(["dev", "run"], { stub, env: { ...env, QT_FFMPEG_DECODING_HW_DEVICE_TYPES: "", QSG_ATLAS_WIDTH: "8192", __EGL_VENDOR_LIBRARY_FILENAMES: "/custom.json", MALLOC_CONF: "narenas:1", QML_IMPORT_PATH: "/own" } });
    assert.deepStrictEqual(run.calls, ["qs  unset 8192 unset /custom.json narenas:1 unset"]);
});

test("values the CLI set for an earlier shell are worked out again, not taken as set by hand", () => {
    const { stub, env } = box({ nvidia: true, nvcuvid: true, vendors: ["0x1002"] });
    const inherited = { QSG_ATLAS_WIDTH: "2048", QSG_ATLAS_HEIGHT: "2048", __EGL_VENDOR_LIBRARY_FILENAMES: "/old.json", QT_FFMPEG_DECODING_HW_DEVICE_TYPES: "cuda", QT_FFMPEG_ENCODING_HW_DEVICE_TYPES: "cuda", MALLOC_CONF: "narenas:1", QML_IMPORT_PATH: "/old/qml", QML_DISK_CACHE_PATH: "/old/qml/units", BANDITSHELL_SHELL_ENV: ALL };
    assert.deepStrictEqual(cli(["dev", "run"], { stub, env: { ...env, ...inherited } }).calls, [`qs unset unset 1024 1024 unset ${FREED} ${BASE_ENV}`]);
});

function cached(env, home) {
    const stub = stubs();
    fs.writeFileSync(path.join(stub.dir, "qs"), '#!/bin/sh\necho "${QML_IMPORT_PATH-unset}|${QML_DISK_CACHE_PATH-unset}|${BANDITSHELL_SHELL_ENV-unset}" >>"$STUB_LOG"\n', { mode: 0o755 });
    return cli(["dev", "run"], { stub, home, env }).calls[0].split("|");
}

test("the shell finds its own files as qs.*, through a path Qt keeps compiled QML for", () => {
    const home = directory("home");
    const [imports, units] = cached({}, home);
    assert.ok(imports.startsWith(path.join(home, ".cache/banditshell/qml/")));
    assert.strictEqual(fs.realpathSync(path.join(imports, "qs")), fs.realpathSync(ROOT));
    assert.strictEqual(units, path.join(imports, "units"));
    assert.deepStrictEqual(cached({}, home).slice(0, 2), [imports, units]);
});

test("an import path of an earlier shell is replaced, one set by hand is kept", () => {
    const home = directory("home");
    const [imports] = cached({ QML_IMPORT_PATH: "/old/qml", QML_DISK_CACHE_PATH: "/old/units", BANDITSHELL_SHELL_ENV: "QML_IMPORT_PATH QML_DISK_CACHE_PATH" }, home);
    assert.notStrictEqual(imports, "/old/qml");
    const [own, units, named] = cached({ QML_IMPORT_PATH: "/own" }, home);
    assert.deepStrictEqual([own, units], ["/own", "unset"]);
    assert.ok(!named.includes("QML_"));
});

test("the shell still starts when the cache folder cannot be written", () => {
    assert.deepStrictEqual(cached({ XDG_CACHE_HOME: "/proc/none" }, directory("home")).slice(0, 2), ["unset", "unset"]);
});

test("a program the shell opens gets none of the values the CLI set, and keeps the user's own", () => {
    const env = { PATH: process.env.PATH, QML_IMPORT_PATH: "/shell/qml", MALLOC_CONF: "narenas:9", BANDITSHELL_SHELL_ENV: "QML_IMPORT_PATH QML_DISK_CACHE_PATH" };
    const said = execFileSync(path.join(ROOT, "scripts/outside.sh"), ["sh", "-c", 'echo "${QML_IMPORT_PATH-unset}|${MALLOC_CONF-unset}|${BANDITSHELL_SHELL_ENV-unset}|$1"', "sh", "a b"], { env, encoding: "utf8" });
    assert.strictEqual(said, "unset|narenas:9|unset|a b\n");
});
