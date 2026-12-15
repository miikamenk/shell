pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.Services
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.misc
import qs.components.widgets
import qs.services

// Always-on fullscreen touch dashboard for a small secondary screen.
// Toggle with `caelestia shell touchdash toggle` (or open/close) or the caelestia:touchdash shortcut.
// While hidden, a small round button on that screen brings it back.
// Settings: Nexus > Panels > Touch dashboard (stored in ~/.config/caelestia/touchdash.json).
Scope {
    id: root

    readonly property string screenName: props.screenOverride || TouchDashConfig.screen
    readonly property ShellScreen targetScreen: Quickshell.screens.find(s => s.name === screenName) ?? null
    readonly property bool available: TouchDashConfig.enabled && targetScreen !== null

    function show(): void {
        props.shown = true;
    }

    function hide(): void {
        props.shown = false;
    }

    PersistentProperties {
        id: props

        property bool shown: true
        property string screenOverride // Set via `touchdash showOn <output>` for previewing elsewhere

        reloadableId: "touchdash"
    }

    // Optionally come back on its own some time after being hidden
    Timer {
        running: root.available && !props.shown && TouchDashConfig.autoRestoreSeconds > 0
        interval: Math.max(1, TouchDashConfig.autoRestoreSeconds) * 1000
        onTriggered: root.show()
    }

    // Wallpaper for the touch screen. The shell's own background is off there (the
    // whole screen is disabled in monitors/<screen>/shell.json to keep the bar away),
    // so draw a slice of the current wallpaper here, behind the dashboard.
    LazyLoader {
        active: root.available && TouchDashConfig.showWallpaper

        StyledWindow {
            id: wallWin

            screen: root.targetScreen
            name: "touchdash-wallpaper"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Background
            color: "black"

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Item {
                anchors.fill: parent
                clip: true

                // Fill at a normal 16:9 shape, then slide it so the chosen band of the
                // image lands on the strip instead of a squashed or centre-only crop
                WallpaperImpl {
                    readonly property real slack: Math.max(0, height - wallWin.height)

                    width: Math.max(wallWin.width, wallWin.height * 16 / 9)
                    height: Math.max(wallWin.height, width * 9 / 16)
                    x: (wallWin.width - width) / 2
                    y: -slack * TouchDashConfig.wallpaperFocus
                }
            }
        }
    }

    LazyLoader {
        active: root.available && props.shown

        StyledWindow {
            screen: root.targetScreen
            name: "touchdash"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            // Only take keyboard focus while a card with text fields (timers, todo, notes) is on screen
            WlrLayershell.keyboardFocus: content.wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Content {
                id: content

                anchors.fill: parent
                targetScreen: root.targetScreen
                monitor: Brightness.getMonitorForScreen(root.targetScreen) ?? null
                onHideRequested: root.hide()
            }
        }
    }

    // Restore button shown in a corner of the touch screen while the dashboard is hidden
    LazyLoader {
        active: root.available && !props.shown && TouchDashConfig.showRestoreButton

        StyledWindow {
            id: restoreWin

            readonly property string corner: TouchDashConfig.restoreCorner
            readonly property real margin: 16 // Tokens need the window's screen, which isn't set yet here

            screen: root.targetScreen
            name: "touchdash-restore"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors.top: corner.startsWith("top")
            anchors.bottom: corner.startsWith("bottom")
            anchors.left: corner.endsWith("Left")
            anchors.right: corner.endsWith("Right")
            margins.top: margin
            margins.bottom: margin
            margins.left: margin
            margins.right: margin

            implicitWidth: restoreBtn.implicitWidth
            implicitHeight: restoreBtn.implicitHeight

            TouchButton {
                id: restoreBtn

                anchors.fill: parent
                type: IconButton.Tonal
                icon: "dashboard"
                onClicked: root.show()
            }
        }
    }

    IpcHandler {
        function toggle(): void {
            props.shown = !props.shown;
        }

        // `show` is swallowed by the qs CLI, so these are open/close
        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        // Move to another output (empty string resets to the configured screen)
        function showOn(output: string): void {
            props.screenOverride = output;
            props.shown = true;
        }

        // Same as tapping the media source chip
        function nextSource(): string {
            const list = Players.list;
            if (!list.length)
                return "no players";
            Players.manualActive = list[(list.indexOf(Players.active) + 1) % list.length];
            return Players.getIdentity(Players.active);
        }

        function status(): string {
            return `shown=${props.shown} screen=${root.screenName} present=${root.targetScreen !== null} enabled=${TouchDashConfig.enabled} lyrics=${Lyrics.hasLyrics ? Lyrics.lyrics.length + " lines" : Lyrics.loading ? "loading" : "none"} (${Lyrics.trackArtist} - ${Lyrics.trackTitle})`;
        }

        target: "touchdash"
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "touchdash"
        description: "Toggle the touch dashboard"
        onPressed: props.shown = !props.shown
    }
}
