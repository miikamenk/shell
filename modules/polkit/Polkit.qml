pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import qs.components.containers
import qs.services

// Polkit authentication agent. The prompt only exists while a request is pending.
Scope {
    id: root

    PolkitAgent {
        id: agent
    }

    LazyLoader {
        active: agent.isActive && !!agent.flow

        Variants {
            model: Screens.screens

            StyledWindow {
                id: win

                required property ShellScreen modelData
                readonly property bool focused: Hypr.monitorFor(modelData) === Hypr.focusedMonitor

                screen: modelData
                name: "polkit"
                WlrLayershell.exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

                anchors.top: true
                anchors.bottom: true
                anchors.left: true
                anchors.right: true

                Prompt {
                    anchors.fill: parent
                    flow: agent.flow
                    showCard: win.focused
                }
            }
        }
    }
}
