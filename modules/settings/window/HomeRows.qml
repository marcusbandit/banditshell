pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.components
import qs.services
import qs.modules.settings
import "../catalogue.js" as Catalogue
import "../places.js" as Places

Grid {
    id: root

    property real rowHeight: SettingsLook.row

    property bool parts: false

    readonly property var tiles: Places.PLACES.filter(p => root.parts || !p.part)
    readonly property real cell: (root.width - (root.columns - 1) * root.spacing) / root.columns

    signal picked(string place)

    columns: root.width < 1000 ? 1 : 2
    spacing: SettingsLook.gap

    function picks(key: string, most: int): var {
        const row = Catalogue.ROW_BY_KEY[key];
        return Catalogue.options(row, SettingsState).slice(0, most).map(o => ({
                    name: Catalogue.sentence(String(o[1])),
                    on: Catalogue.same(o[0], SettingsState.v(key)),
                    pick: () => SettingsState.set(key, o[0])
                }));
    }

    function tongue(name: string): string {
        const plain = name.replace(/\s*\(.*\)$/, "");
        const shared = SettingsState.kbLayouts.filter(l => l.name.replace(/\s*\(.*\)$/, "") === plain).length > 1;
        return Catalogue.sentence(shared ? name : plain);
    }

    function switched(key: string): var {
        return {
            on: !!SettingsState.v(key),
            flip: () => SettingsState.set(key, !SettingsState.v(key))
        };
    }

    readonly property var faces: ({
            internet: {
                status: Catalogue.sentence(SettingsState.networkMissing) || (!SettingsState.v("wifi") ? "Off" : SettingsState.wifiNet || (Network.wiredConnected ? "Wired" : "Not connected")),
                toggle: SettingsState.networkMissing ? null : root.switched("wifi")
            },
            sound: {
                status: Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`,
                slider: {
                    value: Math.min(Audio.volume, Audio.maxVolume),
                    from: 0,
                    to: Audio.maxVolume,
                    step: 0.01,
                    move: v => Audio.setVolume(v)
                }
            },
            screens: {
                status: [String(SettingsState.v("scr:res") ?? "").replace("x", " × "), SettingsState.v("scr:hz") ? `${SettingsState.v("scr:hz")} Hz` : ""].filter(Boolean).join(", "),
                slider: {
                    value: SettingsState.v("level"),
                    from: Catalogue.val(Catalogue.ROW_BY_KEY.level.min, SettingsState),
                    to: Catalogue.val(Catalogue.ROW_BY_KEY.level.max, SettingsState),
                    step: 1,
                    move: v => SettingsState.set("level", v)
                }
            },
            colours: {
                status: Config.values.theme.charAt(0).toUpperCase() + Config.values.theme.slice(1),
                options: root.picks("scheme", 3)
            },
            bluetooth: {
                status: !SettingsState.v("bt") ? "Off" : SettingsState.btConnected.join(", ") || "Nothing connected",
                toggle: root.switched("bt")
            },
            input: {
                status: root.tongue(SettingsState.kbLayouts[0]?.name ?? ""),
                options: SettingsState.kbLayouts.length > 1 ? SettingsState.kbLayouts.slice(0, 3).map((l, i) => ({
                            name: root.tongue(l.name),
                            on: i === 0,
                            pick: () => SettingsState.setLayouts([l].concat(SettingsState.kbLayouts.filter(o => o !== l)))
                        })) : []
            },
            power: {
                status: root.lockText,
                options: SettingsState.profileChoices.length ? root.picks("profile", 3) : []
            },
            apps: {
                status: Update.busy ? "Updating" : SettingsState.updateReady ? `${Update.behind} new` : "Up to date",
                action: {
                    name: Update.busy ? "Updating" : SettingsState.updateReady ? "Update now" : Update.checking ? "Looking" : "Check now",
                    run: () => {
                        if (Update.busy)
                            return;
                        if (SettingsState.updateReady)
                            Update.apply();
                        else
                            Update.check();
                    }
                }
            }
        })

    readonly property string lockText: {
        const row = Catalogue.ROW_BY_KEY.idleLock;
        const held = Catalogue.val(row.held, SettingsState);
        const after = held ?? Catalogue.optionLabel(row, SettingsState, SettingsState.v("idleLock"));
        if (!after || after === "not shown")
            return "";
        return /never|off/i.test(String(after)) ? "Never locks" : `Locks after ${after}`;
    }

    Repeater {
        model: root.tiles

        delegate: HomeRow {
            required property var modelData

            readonly property var face: root.faces[modelData.id] ?? ({})

            width: root.cell
            minHeight: root.rowHeight
            place: modelData.id
            label: modelData.name
            icon: modelData.icon
            detail: face.status ?? ""
            detailColour: Appearance.colour.textDim
            on: !face.toggle || face.toggle.on
            toggle: face.toggle ?? null
            slider: face.slider ?? null
            options: face.options ?? []
            action: face.action ?? null
            onActivated: root.picked(modelData.id)
        }
    }
}
