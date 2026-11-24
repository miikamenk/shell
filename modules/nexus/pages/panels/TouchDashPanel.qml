pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.modules.nexus.common
import qs.modules.touchdash

// Settings for the always-on touch screen dashboard (modules/touchdash).
// Stored in ~/.config/caelestia/touchdash.json rather than shell.json.
PageBase {
    id: root

    readonly property list<MenuItem> cornerItems: [
        MenuItem {
            text: qsTr("Top left")
            value: "topLeft"
        },
        MenuItem {
            text: qsTr("Top right")
            value: "topRight"
        },
        MenuItem {
            text: qsTr("Bottom left")
            value: "bottomLeft"
        },
        MenuItem {
            text: qsTr("Bottom right")
            value: "bottomRight"
        }
    ]

    title: qsTr("Touch dashboard")
    isSubPage: true

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // General
        SectionHeader {
            first: true
            text: qsTr("General")
        }

        ToggleRow {
            first: true
            text: qsTr("Enabled")
            subtext: qsTr("Fullscreen dashboard on a touch screen (Super+Ctrl+M toggles it)")
            checked: TouchDashConfig.enabled
            onToggled: TouchDashConfig.enabled = checked
        }

        SelectRow {
            id: screenRow

            last: true
            label: qsTr("Screen")
            subtext: qsTr("Output the dashboard lives on")
            menuItems: screenItems.instances
            active: screenItems.instances.find(i => i.value === TouchDashConfig.screen) ?? null
            fallbackText: TouchDashConfig.screen || qsTr("None")
            fallbackIcon: "monitor"
            onSelected: item => TouchDashConfig.screen = item.value

            Variants {
                id: screenItems

                model: Quickshell.screens

                MenuItem {
                    required property ShellScreen modelData

                    text: modelData.model ? `${modelData.name} (${modelData.model.trim()})` : modelData.name
                    value: modelData.name
                }
            }
        }

        // Cards
        SectionHeader {
            text: qsTr("Cards")
        }

        ToggleRow {
            first: true
            text: qsTr("Clock")
            subtext: qsTr("Time, date and the hide button")
            checked: TouchDashConfig.showClock
            onToggled: TouchDashConfig.showClock = checked
        }

        ToggleRow {
            text: qsTr("CPU and GPU")
            subtext: qsTr("Usage and temperatures")
            checked: TouchDashConfig.showSystem
            onToggled: TouchDashConfig.showSystem = checked
        }

        ToggleRow {
            last: true
            text: qsTr("Memory and storage")
            subtext: qsTr("RAM and disk usage")
            checked: TouchDashConfig.showMemory
            onToggled: TouchDashConfig.showMemory = checked
        }

        // Media
        SectionHeader {
            text: qsTr("Media")
        }

        ToggleRow {
            first: true
            text: qsTr("Source switcher")
            subtext: qsTr("Tap the player name to switch between media players")
            checked: TouchDashConfig.showSourcePicker
            onToggled: TouchDashConfig.showSourcePicker = checked
        }

        ToggleRow {
            last: true
            text: qsTr("Lyrics")
            subtext: qsTr("Show synced lyrics beside the controls when the track has them")
            checked: TouchDashConfig.showLyrics
            onToggled: TouchDashConfig.showLyrics = checked
        }

        // Hidden state
        SectionHeader {
            text: qsTr("When hidden")
        }

        ToggleRow {
            first: true
            text: qsTr("Restore button")
            subtext: qsTr("Small button on the touch screen that brings the dashboard back")
            checked: TouchDashConfig.showRestoreButton
            onToggled: TouchDashConfig.showRestoreButton = checked
        }

        SelectRow {
            label: qsTr("Button position")
            subtext: qsTr("Corner of the touch screen")
            menuItems: root.cornerItems
            active: root.cornerItems.find(i => i.value === TouchDashConfig.restoreCorner) ?? root.cornerItems[3]
            onSelected: item => TouchDashConfig.restoreCorner = item.value
        }

        StepperRow {
            last: true
            label: qsTr("Bring back after")
            subtext: TouchDashConfig.autoRestoreSeconds > 0 ? qsTr("Seconds until it reappears by itself") : qsTr("Off, stays hidden until restored")
            value: TouchDashConfig.autoRestoreSeconds
            from: 0
            to: 3600
            stepSize: 30
            onMoved: v => TouchDashConfig.autoRestoreSeconds = Math.round(v)
        }
    }
}
