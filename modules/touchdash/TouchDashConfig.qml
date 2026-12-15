pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Settings for the touch dashboard, stored in ~/.config/caelestia/touchdash.json.
// Edited from Nexus (Panels > Touch dashboard); hand edits to the file reload live.
Singleton {
    id: root

    property alias enabled: adapter.enabled
    property alias screen: adapter.screen
    property alias showLyrics: adapter.showLyrics
    property alias showSourcePicker: adapter.showSourcePicker
    property alias showRestoreButton: adapter.showRestoreButton
    property alias restoreCorner: adapter.restoreCorner
    property alias autoRestoreSeconds: adapter.autoRestoreSeconds
    property alias showWallpaper: adapter.showWallpaper
    property alias wallpaperFocus: adapter.wallpaperFocus
    property alias wallpaperDim: adapter.wallpaperDim
    property alias showGlucose: adapter.showGlucose
    property alias nightscoutUrl: adapter.nightscoutUrl
    property alias nightscoutToken: adapter.nightscoutToken
    property alias glucoseUnit: adapter.glucoseUnit

    // Every card the dashboard can show. size is the default width on a landscape strip,
    // height is used instead in portrait.
    readonly property var cardInfo: ({
            clock: {
                name: qsTr("Clock"),
                icon: "schedule",
                size: 240,
                height: 300
            },
            media: {
                name: qsTr("Media"),
                icon: "music_note",
                size: 920,
                height: 640
            },
            cpu: {
                name: qsTr("CPU"),
                icon: "memory",
                size: 360,
                height: 220
            },
            gpu: {
                name: qsTr("GPU"),
                icon: "monitor",
                size: 360,
                height: 220
            },
            memory: {
                name: qsTr("Memory"),
                icon: "memory_alt",
                size: 300,
                height: 220
            },
            storage: {
                name: qsTr("Storage"),
                icon: "hard_disk",
                size: 300,
                height: 220
            },
            network: {
                name: qsTr("Network"),
                icon: "lan",
                size: 360,
                height: 260
            },
            calendar: {
                name: qsTr("Calendar"),
                icon: "calendar_month",
                size: 420,
                height: 400
            },
            timers: {
                name: qsTr("Timers"),
                icon: "timer",
                size: 440,
                height: 380
            },
            focus: {
                name: qsTr("Pomodoro"),
                icon: "self_improvement",
                size: 440,
                height: 380
            },
            todo: {
                name: qsTr("Todo"),
                icon: "checklist",
                size: 440,
                height: 300
            },
            notes: {
                name: qsTr("Notes"),
                icon: "sticky_note_2",
                size: 440,
                height: 180
            }
        })

    readonly property var defaultCards: [
        {
            id: "clock",
            enabled: true,
            size: 240,
            stack: false
        },
        {
            id: "media",
            enabled: true,
            size: 920,
            stack: false
        },
        {
            id: "cpu",
            enabled: true,
            size: 360,
            stack: false
        },
        {
            id: "gpu",
            enabled: true,
            size: 360,
            stack: true
        },
        {
            id: "memory",
            enabled: true,
            size: 300,
            stack: false
        },
        {
            id: "storage",
            enabled: true,
            size: 300,
            stack: true
        },
        {
            id: "calendar",
            enabled: true,
            size: 420,
            stack: false
        },
        {
            id: "timers",
            enabled: true,
            size: 440,
            stack: false
        },
        {
            id: "focus",
            enabled: true,
            size: 440,
            stack: false
        },
        {
            id: "todo",
            enabled: true,
            size: 440,
            stack: false
        },
        {
            id: "notes",
            enabled: true,
            size: 440,
            stack: true
        }
    ]

    // Saved list with unknown ids dropped and missing fields filled in
    readonly property var cards: {
        const raw = Array.isArray(adapter.cards) && adapter.cards.length ? adapter.cards : defaultCards;
        return raw.filter(c => c && cardInfo[c.id]).map(c => ({
                    id: c.id,
                    enabled: c.enabled ?? true,
                    size: c.size > 0 ? c.size : cardInfo[c.id].size,
                    stack: c.stack ?? false
                }));
    }

    function setCards(list: var): void {
        adapter.cards = list.map(c => ({
                    id: c.id,
                    enabled: c.enabled,
                    size: c.size,
                    stack: c.stack
                }));
    }

    function updateCard(index: int, patch: var): void {
        setCards(cards.map((c, i) => i === index ? Object.assign({}, c, patch) : c));
    }

    function moveCard(from: int, to: int): void {
        const list = cards.slice();
        list.splice(to, 0, list.splice(from, 1)[0]);
        setCards(list);
    }

    function removeCard(index: int): void {
        setCards(cards.filter((_, i) => i !== index));
    }

    function addCard(id: string): void {
        setCards(cards.concat([
            {
                id,
                enabled: true,
                size: cardInfo[id].size,
                stack: false
            }
        ]));
    }

    function resetCards(): void {
        adapter.cards = [];
    }

    FileView {
        path: `${Paths.config}/touchdash.json`
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                writeAdapter();
        }

        JsonAdapter {
            id: adapter

            property bool enabled: true
            property string screen: "HDMI-A-2"
            // Cards on the strip, in order: { id, enabled, size, stack }
            // size = width in px (landscape); stack = share the previous card's column
            property var cards: []
            property bool showLyrics: true
            property bool showSourcePicker: true
            property bool showRestoreButton: true
            property string restoreCorner: "bottomRight" // topLeft | topRight | bottomLeft | bottomRight
            property int autoRestoreSeconds: 0 // 0 = never bring it back by itself
            property bool showWallpaper: true
            property real wallpaperFocus: 0.5 // which band of the wallpaper shows: 0 = top, 1 = bottom
            property int wallpaperDim: 45 // % darkening behind the cards so text stays readable
            // Blood sugar from Nightscout: touch clock card, bar, top dashboard and lock screen
            property bool showGlucose: true
            property string nightscoutUrl: "" // e.g. http://192.168.1.52:1337, empty hides it
            property string nightscoutToken: "" // read-only access token, not the API secret
            property string glucoseUnit: "mmol" // mmol | mgdl
        }
    }
}
