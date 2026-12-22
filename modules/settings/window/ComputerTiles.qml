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

    property real roomHeight: 0

    readonly property real gap: Appearance.padding.normal
    readonly property var tiles: Places.PLACES.filter(p => !p.part)
    readonly property real leastHeight: 156
    readonly property real cell: (root.width - (root.columns - 1) * root.gap) / root.columns
    readonly property int lines: Math.ceil(root.tiles.length / root.columns)
    readonly property real cellHeight: Math.max(root.leastHeight, Math.min(230, (root.roomHeight - (root.lines - 1) * root.gap) / root.lines))

    signal picked(string place)

    columns: root.width < 640 ? 1 : root.width < 1180 ? 2 : 4
    spacing: root.gap

    function picks(key: string, most: int): var {
        const row = Catalogue.ROW_BY_KEY[key];
        return Catalogue.options(row, SettingsState).slice(0, most).map(o => ({
                    name: Catalogue.sentence(String(o[1])),
                    on: Catalogue.same(o[0], SettingsState.v(key)),
                    pick: () => SettingsState.set(key, o[0])
                }));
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
                toggle: SettingsState.networkMissing ? null : root.switched("wifi"),
                options: Network.enabled ? Network.networks.filter(n => n.known || n.connected).slice(0, 2).map(n => ({
                            name: n.name,
                            on: !!n.connected,
                            pick: () => n.connected ? null : Network.join(n, "")
                        })) : []
            },
            sound: {
                status: Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`,
                slider: {
                    value: Math.min(Audio.volume, Audio.maxVolume),
                    from: 0,
                    to: Audio.maxVolume,
                    step: 0.01,
                    move: v => Audio.setVolume(v)
                },
                options: SettingsState.outputs.length > 1 ? root.picks("output", 2) : []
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
                toggle: root.switched("bt"),
                options: SettingsState.v("bt") ? Bluetooth.known.slice(0, 2).map(d => ({
                            name: d.name || d.deviceName,
                            on: d.connected,
                            pick: () => Bluetooth.toggleDevice(d)
                        })) : []
            },
            input: {
                status: Catalogue.sentence(SettingsState.kbLayouts[0]?.name ?? ""),
                options: SettingsState.kbLayouts.length > 1 ? SettingsState.kbLayouts.slice(0, 3).map((l, i) => ({
                            name: Catalogue.sentence(l.name),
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
                options: [{
                        name: Update.busy ? "Updating" : SettingsState.updateReady ? "Update now" : Update.checking ? "Looking" : "Check now",
                        on: false,
                        pick: () => {
                            if (Update.busy)
                                return;
                            if (SettingsState.updateReady)
                                Update.apply();
                            else
                                Update.check();
                        }
                    }]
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

        delegate: ComputerTile {
            required property var modelData

            readonly property var face: root.faces[modelData.id] ?? ({})

            width: root.cell
            height: root.cellHeight
            name: modelData.name
            icon: modelData.icon
            status: face.status ?? ""
            toggle: face.toggle ?? null
            slider: face.slider ?? null
            options: face.options ?? []
            onClicked: root.picked(modelData.id)
        }
    }
}
