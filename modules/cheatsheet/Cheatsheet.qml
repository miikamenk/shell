pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components.containers
import qs.components.misc
import qs.services

// Keybind cheatsheet overlay, read from hyprctl each time it opens.
Scope {
    id: root

    function open(): void {
        // Pinned on open so it doesn't jump monitors when focus moves
        loader.targetScreen = Screens.screens.find(s => Hypr.monitorFor(s) === Hypr.focusedMonitor) ?? Screens.screens[0] ?? null;
        loader.activeAsync = true;
    }

    function toggle(): void {
        if (loader.active)
            loader.active = false;
        else
            open();
    }

    LazyLoader {
        id: loader

        property ShellScreen targetScreen

        StyledWindow {
            screen: loader.targetScreen
            name: "cheatsheet"
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true

            Content {
                anchors.fill: parent
                onCloseRequested: loader.active = false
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
            loader.active = false;
        }

        target: "cheatsheet"
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        // qmllint enable unresolved-type
        name: "cheatsheet"
        description: "Toggle keybind cheatsheet"
        onPressed: root.toggle()
    }
}
