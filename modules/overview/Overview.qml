pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.components.containers
import qs.components.misc
import qs.services

// Workspace overview. Nothing exists (or captures) while it's closed.
Scope {
    id: root

    function open(): void {
        if (!GlobalConfig.overview.enabled)
            return;
        // Pinned on open so it doesn't jump monitors when focus moves
        loader.targetScreen = Screens.screens.find(s => Hypr.monitorFor(s) === Hypr.focusedMonitor) ?? Screens.screens[0] ?? null;
        loader.activeAsync = true;
    }

    function close(): void {
        loader.active = false;
    }

    function toggle(): void {
        if (loader.active)
            close();
        else
            open();
    }

    LazyLoader {
        id: loader

        property ShellScreen targetScreen

        StyledWindow {
            id: win

            screen: loader.targetScreen
            name: "overview"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Content {
                anchors.fill: parent
                screen: win.screen
                onCloseRequested: root.close()
            }
        }
    }

    IpcHandler {
        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }

        target: "overview"
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "overview"
        description: "Toggle workspace overview"
        onPressed: root.toggle()
    }
}
