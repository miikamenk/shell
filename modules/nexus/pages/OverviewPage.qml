pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    // Mapped to GlobalConfig.overview.preset
    readonly property list<MenuItem> presetItems: [
        MenuItem {
            text: Tr.trCtx("Detailed", "overview preset")
            icon: "view_comfy_alt"
        },
        MenuItem {
            text: Tr.trCtx("Balanced", "overview preset")
            icon: "grid_view"
        },
        MenuItem {
            text: Tr.trCtx("Compact", "overview preset")
            icon: "apps"
        },
        MenuItem {
            text: Tr.trCtx("Dense", "overview preset")
            icon: "grid_on"
        },
        MenuItem {
            text: Tr.trCtx("Custom", "overview preset")
            icon: "tune"
        }
    ]
    readonly property list<string> presetValues: ["detailed", "balanced", "compact", "dense", "custom"]
    readonly property list<string> presetDescriptions: [Tr.tr("3 workspaces with live previews and window titles"), Tr.tr("6 workspaces with live previews"), Tr.tr("8 workspaces with app icons and titles"), Tr.tr("15 workspaces with app icons only"), Tr.tr("Pick the grid and preview style yourself")]

    // Mapped to GlobalConfig.overview.previewMode
    readonly property list<MenuItem> modeItems: [
        MenuItem {
            text: Tr.trCtx("Live", "overview preview mode")
            icon: "live_tv"
        },
        MenuItem {
            text: Tr.trCtx("Snapshot", "overview preview mode")
            icon: "photo"
        },
        MenuItem {
            text: Tr.trCtx("Icons", "overview preview mode")
            icon: "apps"
        },
        MenuItem {
            text: Tr.trCtx("Minimal", "overview preview mode")
            icon: "crop_square"
        }
    ]
    readonly property list<string> modeValues: ["live", "static", "icons", "minimal"]
    readonly property int presetIndex: Math.max(0, presetValues.indexOf(GlobalConfig.overview.preset))
    readonly property bool custom: GlobalConfig.overview.preset === "custom"

    title: Tr.tr("Overview")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // General
        SectionHeader {
            first: true
            text: Tr.tr("General")
        }

        ToggleRow {
            first: true
            text: Tr.trCtx("Enabled", "toggle label")
            subtext: Tr.tr("Show the workspace overview when its shortcut is pressed")
            checked: GlobalConfig.overview.enabled
            onToggled: GlobalConfig.overview.enabled = checked
        }

        SelectRow {
            last: true
            label: Tr.tr("Density")
            subtext: root.presetDescriptions[root.presetIndex]
            menuItems: root.presetItems
            active: root.presetItems[root.presetIndex]
            onSelected: item => GlobalConfig.overview.preset = root.presetValues[root.presetItems.indexOf(item)]
        }

        // Custom layout
        SectionHeader {
            visible: root.custom
            text: Tr.tr("Custom layout")
        }

        StepperRow {
            visible: root.custom
            first: true
            label: Tr.tr("Rows")
            value: GlobalConfig.overview.rows
            from: 1
            to: 6
            stepSize: 1
            onMoved: v => GlobalConfig.overview.rows = Math.round(v)
        }

        StepperRow {
            visible: root.custom
            label: Tr.tr("Columns")
            value: GlobalConfig.overview.columns
            from: 1
            to: 10
            stepSize: 1
            onMoved: v => GlobalConfig.overview.columns = Math.round(v)
        }

        SelectRow {
            visible: root.custom
            label: Tr.tr("Window previews")
            subtext: Tr.tr("Live previews look best, icons are lightest")
            menuItems: root.modeItems
            active: root.modeItems[Math.max(0, root.modeValues.indexOf(GlobalConfig.overview.previewMode))]
            onSelected: item => GlobalConfig.overview.previewMode = root.modeValues[root.modeItems.indexOf(item)]
        }

        ToggleRow {
            visible: root.custom
            last: true
            text: Tr.tr("Window titles")
            subtext: Tr.tr("Label each window with its title")
            checked: GlobalConfig.overview.showWindowTitles
            onToggled: GlobalConfig.overview.showWindowTitles = checked
        }

        // Display
        SectionHeader {
            text: Tr.tr("Display")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Workspace numbers")
            checked: GlobalConfig.overview.showWorkspaceNumbers
            onToggled: GlobalConfig.overview.showWorkspaceNumbers = checked
        }

        ToggleRow {
            text: Tr.tr("Show empty workspaces")
            subtext: Tr.tr("Off packs occupied workspaces together")
            checked: GlobalConfig.overview.showEmpty
            onToggled: GlobalConfig.overview.showEmpty = checked
        }

        StepperRow {
            last: true
            label: Tr.tr("Maximum width")
            subtext: Tr.tr("Share of the screen width the grid may use")
            value: GlobalConfig.overview.maxWidth
            from: 0.4
            to: 1
            stepSize: 0.05
            onMoved: v => GlobalConfig.overview.maxWidth = v
        }
    }
}
