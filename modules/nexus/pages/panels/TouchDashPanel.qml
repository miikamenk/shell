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

    readonly property list<MenuItem> unitItems: [
        MenuItem {
            text: qsTr("mmol/L")
            value: "mmol"
        },
        MenuItem {
            text: qsTr("mg/dL")
            value: "mgdl"
        }
    ]

    readonly property list<MenuItem> focusItems: [
        MenuItem {
            text: qsTr("Top")
            value: 0
        },
        MenuItem {
            text: qsTr("Upper middle")
            value: 0.25
        },
        MenuItem {
            text: qsTr("Middle")
            value: 0.5
        },
        MenuItem {
            text: qsTr("Lower middle")
            value: 0.75
        },
        MenuItem {
            text: qsTr("Bottom")
            value: 1
        }
    ]

    // Card being edited in the "Card size" section
    property int editIndex: 0
    readonly property var editCard: TouchDashConfig.cards[editIndex] ?? null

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

        // Wallpaper
        SectionHeader {
            text: qsTr("Wallpaper")
        }

        ToggleRow {
            first: true
            text: qsTr("Show wallpaper")
            subtext: qsTr("A slice of the current wallpaper behind the cards and while hidden")
            checked: TouchDashConfig.showWallpaper
            onToggled: TouchDashConfig.showWallpaper = checked
        }

        SelectRow {
            label: qsTr("Visible part")
            subtext: qsTr("Which band of the wallpaper fits on the strip")
            menuItems: root.focusItems
            active: root.focusItems.reduce((a, b) => Math.abs(b.value - TouchDashConfig.wallpaperFocus) < Math.abs(a.value - TouchDashConfig.wallpaperFocus) ? b : a)
            onSelected: item => TouchDashConfig.wallpaperFocus = item.value
        }

        StepperRow {
            last: true
            label: qsTr("Dim behind cards (%)")
            subtext: qsTr("Darkens the wallpaper while the dashboard is shown")
            value: TouchDashConfig.wallpaperDim
            from: 0
            to: 100
            stepSize: 5
            onMoved: v => TouchDashConfig.wallpaperDim = Math.round(v)
        }

        // Blood sugar on the clock card
        SectionHeader {
            text: qsTr("Blood sugar")
        }

        ToggleRow {
            first: true
            text: qsTr("Show blood sugar")
            subtext: qsTr("Nightscout reading on this clock, the bar, the dashboard and the lock screen")
            checked: TouchDashConfig.showGlucose
            onToggled: TouchDashConfig.showGlucose = checked
        }

        TextFieldRow {
            label: qsTr("Nightscout URL")
            subtext: qsTr("Empty hides the reading")
            value: TouchDashConfig.nightscoutUrl
            placeholderText: "http://192.168.1.52:1337"
            onEditingFinished: value => TouchDashConfig.nightscoutUrl = value.trim()
        }

        TextFieldRow {
            label: qsTr("Access token")
            subtext: qsTr("A read-only token, never the API secret")
            value: TouchDashConfig.nightscoutToken
            placeholderText: "dashboard-0123456789abcdef"
            field.echoMode: TextInput.Password
            onEditingFinished: value => TouchDashConfig.nightscoutToken = value.trim()
        }

        SelectRow {
            last: true
            label: qsTr("Units")
            menuItems: root.unitItems
            active: root.unitItems.find(i => i.value === TouchDashConfig.glucoseUnit) ?? root.unitItems[0]
            onSelected: item => TouchDashConfig.glucoseUnit = item.value
        }

        // Cards
        SectionHeader {
            text: qsTr("Cards")
        }

        // Drag to reorder; each column of cards is a stopping point when swiping the strip
        ListEditor {
            function labelFor(item: var): string {
                const info = TouchDashConfig.cardInfo[item.id];
                const name = info?.name ?? item.id;
                return item.stack ? qsTr("%1 (stacked)").arg(name) : name;
            }

            function toggledFor(item: var): bool {
                return item.enabled;
            }

            z: 1
            first: true
            values: TouchDashConfig.cards
            onItemMoved: (from, to) => TouchDashConfig.moveCard(from, to)
            onItemRemoved: index => {
                TouchDashConfig.removeCard(index);
                root.editIndex = Math.min(root.editIndex, TouchDashConfig.cards.length - 1);
            }
            onItemToggled: (index, checked) => TouchDashConfig.updateCard(index, {
                    enabled: checked
                })
        }

        DialogSelectButton {
            rootParent: root.flickable
            icon: "add"
            label: qsTr("Add card")
            header: qsTr("Add a card")
            acceptLabel: qsTr("Add")

            // Cards not on the strip yet
            model: Object.keys(TouchDashConfig.cardInfo).filter(id => !TouchDashConfig.cards.some(c => c.id === id)).map(id => ({
                        id,
                        label: TouchDashConfig.cardInfo[id].name
                    }))

            onAccepted: {
                if (selectedItem)
                    TouchDashConfig.addCard(selectedItem);
            }
        }

        // Size and stacking of one card at a time
        SectionHeader {
            text: qsTr("Card size")
        }

        SelectRow {
            first: true
            label: qsTr("Card")
            subtext: qsTr("Which card the settings below change")
            menuItems: cardItems.instances
            active: cardItems.instances[root.editIndex] ?? null
            fallbackText: qsTr("None")
            fallbackIcon: "dashboard"
            onSelected: item => root.editIndex = item.value

            Variants {
                id: cardItems

                model: TouchDashConfig.cards.map((c, i) => ({
                            index: i,
                            id: c.id
                        }))

                MenuItem {
                    required property var modelData

                    text: TouchDashConfig.cardInfo[modelData.id]?.name ?? modelData.id
                    icon: TouchDashConfig.cardInfo[modelData.id]?.icon ?? ""
                    value: modelData.index
                }
            }
        }

        StepperRow {
            label: qsTr("Width (px)")
            subtext: root.editCard?.stack ? qsTr("Stacked cards use the width of the card they sit under") : qsTr("On a wide strip; the strip is %1 px across").arg(TouchDashConfig.screen ? (Quickshell.screens.find(s => s.name === TouchDashConfig.screen)?.width ?? "?") : "?")
            value: root.editCard?.size ?? 0
            from: 80
            to: 1900
            stepSize: 20
            onMoved: v => TouchDashConfig.updateCard(root.editIndex, {
                    size: Math.round(v)
                })
        }

        ToggleRow {
            text: qsTr("Stack under the previous card")
            subtext: qsTr("Shares a column with the card above it in the list, so they scroll together")
            checked: root.editCard?.stack ?? false
            onToggled: TouchDashConfig.updateCard(root.editIndex, {
                    stack: checked
                })
        }

        RowButton {
            last: true
            icon: "restart_alt"
            text: qsTr("Reset cards")
            subtext: qsTr("Back to the default order, sizes and stacking")
            onClicked: {
                TouchDashConfig.resetCards();
                root.editIndex = 0;
            }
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
