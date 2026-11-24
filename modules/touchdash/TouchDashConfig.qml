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
    property alias showClock: adapter.showClock
    property alias showSystem: adapter.showSystem
    property alias showMemory: adapter.showMemory
    property alias showLyrics: adapter.showLyrics
    property alias showSourcePicker: adapter.showSourcePicker
    property alias showRestoreButton: adapter.showRestoreButton
    property alias restoreCorner: adapter.restoreCorner
    property alias autoRestoreSeconds: adapter.autoRestoreSeconds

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
            property bool showClock: true
            property bool showSystem: true
            property bool showMemory: true
            property bool showLyrics: true
            property bool showSourcePicker: true
            property bool showRestoreButton: true
            property string restoreCorner: "bottomRight" // topLeft | topRight | bottomLeft | bottomRight
            property int autoRestoreSeconds: 0 // 0 = never bring it back by itself
        }
    }
}
