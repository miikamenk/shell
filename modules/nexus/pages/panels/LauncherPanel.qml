pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.modules.nexus.common

PageBase {
    id: root

    readonly property list<MenuItem> fileBackendItems: [
        MenuItem {
            text: "fd"
            icon: "manage_search"
        },
        MenuItem {
            text: "plocate"
            icon: "database"
        }
    ]
    readonly property list<string> fileBackendValues: ["fd", "plocate"]
    readonly property list<var> engineFields: [
        {
            key: "key",
            label: Tr.tr("Key"),
            type: "text",
            hint: Tr.tr("Type this after the prefix to search only this engine"),
            placeholder: "yt",
            defaultValue: ""
        },
        {
            key: "name",
            label: Tr.tr("Name"),
            type: "text",
            placeholder: "YouTube",
            defaultValue: ""
        },
        {
            key: "icon",
            label: Tr.tr("Icon"),
            type: "text",
            hint: Tr.tr("Material symbol name"),
            placeholder: "travel_explore",
            defaultValue: "travel_explore"
        },
        {
            key: "url",
            label: Tr.tr("URL"),
            type: "text",
            hint: Tr.tr("%s is replaced with the search"),
            placeholder: "https://www.youtube.com/results?search_query=%s",
            defaultValue: ""
        }
    ]

    title: Tr.tr("Launcher")
    isSubPage: true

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
            checked: Config.launcher.enabled
            onToggled: GlobalConfig.launcher.enabled = checked
        }

        ToggleRow {
            text: Tr.tr("Show on hover")
            subtext: Tr.tr("Reveal when the cursor reaches the screen edge")
            checked: Config.launcher.showOnHover
            onToggled: GlobalConfig.launcher.showOnHover = checked
        }

        TextFieldRow {
            id: prefixRow

            label: Tr.tr("Action prefix")
            subtext: Tr.tr("Prefix used to run actions in the launcher")
            errorText: Tr.tr("Prefix must not be alphanumeric")
            value: GlobalConfig.launcher.actionPrefix === ">" ? "" : GlobalConfig.launcher.actionPrefix // TODO: replace with empty only when not loaded once loaded state is exposed
            placeholderText: ">"
            maximumLength: 1
            smallField: true
            validate: /^[^a-zA-Z0-9\s]$/
            onEditingFinished: value => {
                if (!field.valid)
                    return;
                /// TODO: replace with GlobalConfig.launcher.resetOption("actionPrefix") on empty commit when reset is fixed
                GlobalConfig.launcher.actionPrefix = value || ">";
                if (GlobalConfig.launcher.actionPrefix === ">")
                    clear();
            }
        }

        TextFieldRow {
            id: specialPrefixRow

            last: true
            label: Tr.tr("Special prefix")
            subtext: Tr.tr("Prefix used for special launcher modes")
            errorText: Tr.tr("Prefix must not be alphanumeric")
            value: GlobalConfig.launcher.specialPrefix === "@" ? "" : GlobalConfig.launcher.specialPrefix
            placeholderText: "@"
            maximumLength: 1
            smallField: true
            validate: /^[^a-zA-Z0-9\s]$/
            onEditingFinished: value => {
                if (!field.valid)
                    return;
                GlobalConfig.launcher.specialPrefix = value || "@";
                if (GlobalConfig.launcher.specialPrefix === "@")
                    clear();
            }
        }

        // Display
        SectionHeader {
            text: Tr.tr("Display")
        }

        StepperRow {
            first: true
            label: Tr.tr("Max items shown")
            value: Config.launcher.maxShown
            from: 1
            to: 20
            stepSize: 1
            onMoved: v => GlobalConfig.launcher.maxShown = v
        }

        StepperRow {
            label: Tr.tr("Max wallpapers")
            value: Config.launcher.maxWallpapers
            from: 1
            to: 30
            stepSize: 1
            onMoved: v => GlobalConfig.launcher.maxWallpapers = v
        }

        StepperRow {
            last: true
            label: Tr.tr("Drag threshold")
            subtext: Tr.tr("Pixels dragged before the launcher opens")
            value: Config.launcher.dragThreshold
            from: 0
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.launcher.dragThreshold = v
        }

        // Behaviour
        SectionHeader {
            text: Tr.tr("Behaviour")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Vim keybinds")
            subtext: Tr.tr("Navigate results with Ctrl+hjkl")
            checked: GlobalConfig.launcher.vimKeybinds
            onToggled: GlobalConfig.launcher.vimKeybinds = checked
        }

        ToggleRow {
            text: Tr.tr("Enable dangerous actions")
            subtext: Tr.tr("Allow actions that shut down or log out")
            checked: GlobalConfig.launcher.enableDangerousActions
            onToggled: GlobalConfig.launcher.enableDangerousActions = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Inline conversions")
            subtext: Tr.tr("Convert units and currencies typed straight into the search, like \"10 usd to eur\"")
            checked: GlobalConfig.launcher.inlineConversion
            onToggled: GlobalConfig.launcher.inlineConversion = checked
        }

        // Fuzzy search
        SectionHeader {
            text: Tr.tr("Fuzzy search")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Apps")
            checked: GlobalConfig.launcher.useFuzzy.apps
            onToggled: GlobalConfig.launcher.useFuzzy.apps = checked
        }

        ToggleRow {
            text: Tr.tr("Actions")
            checked: GlobalConfig.launcher.useFuzzy.actions
            onToggled: GlobalConfig.launcher.useFuzzy.actions = checked
        }

        ToggleRow {
            text: Tr.tr("Schemes")
            checked: GlobalConfig.launcher.useFuzzy.schemes
            onToggled: GlobalConfig.launcher.useFuzzy.schemes = checked
        }

        ToggleRow {
            text: Tr.tr("Variants")
            checked: GlobalConfig.launcher.useFuzzy.variants
            onToggled: GlobalConfig.launcher.useFuzzy.variants = checked
        }

        ToggleRow {
            last: true
            text: Tr.tr("Wallpapers")
            checked: GlobalConfig.launcher.useFuzzy.wallpapers
            onToggled: GlobalConfig.launcher.useFuzzy.wallpapers = checked
        }

        // Actions
        SectionHeader {
            text: Tr.tr("Actions")
        }

        NavRow {
            first: true
            last: true
            icon: "bolt"
            text: Tr.tr("Launcher actions")
            subtext: Tr.tr("%n action(s)", "", GlobalConfig.launcher.actions.length)
            onClicked: root.nState.openSubPage(15)
        }

        // Shell commands
        SectionHeader {
            text: Tr.tr("Shell commands")
        }

        TextFieldRow {
            first: true
            last: true
            label: Tr.tr("Prefix")
            subtext: Tr.tr("Start with this to run a shell command, empty turns it off")
            value: GlobalConfig.launcher.commandPrefix
            placeholderText: Tr.trCtx("Off", "launcher prefix disabled")
            maximumLength: 2
            smallField: true
            validate: /^[^a-zA-Z0-9\s]{1,2}$/
            onEditingFinished: value => {
                if (!value || field.valid)
                    GlobalConfig.launcher.commandPrefix = value;
            }
        }

        // Web search
        SectionHeader {
            text: Tr.tr("Web search")
        }

        TextFieldRow {
            first: true
            label: Tr.tr("Prefix")
            subtext: Tr.tr("Start a search with this to search the web, empty turns it off")
            value: GlobalConfig.launcher.webPrefix
            placeholderText: Tr.trCtx("Off", "launcher prefix disabled")
            maximumLength: 2
            smallField: true
            validate: /^[^a-zA-Z0-9\s]{1,2}$/
            onEditingFinished: value => {
                if (!value || field.valid)
                    GlobalConfig.launcher.webPrefix = value;
            }
        }

        TextFieldRow {
            label: Tr.tr("Default engine")
            subtext: Tr.tr("Key of the engine listed first")
            value: GlobalConfig.launcher.defaultWebEngine
            smallField: true
            onEditingFinished: value => GlobalConfig.launcher.defaultWebEngine = value
        }

        ObjectListEditor {
            function labelFor(item: var): string {
                return item.name || Tr.tr("Unnamed engine");
            }

            function subtextFor(item: var): string {
                return item.key ? `${GlobalConfig.launcher.webPrefix}${item.key} · ${item.url}` : item.url;
            }

            first: false
            rootParent: root.flickable
            values: GlobalConfig.launcher.webEngines
            fields: root.engineFields
            rowIcon: "travel_explore"
            addLabel: Tr.tr("Add engine")
            addHeader: Tr.tr("Add search engine")
            editHeader: Tr.tr("Edit search engine")
            emptyLabel: Tr.tr("No search engines")
            onEdited: values => GlobalConfig.launcher.webEngines = values
        }

        // File search
        SectionHeader {
            text: Tr.tr("File search")
        }

        TextFieldRow {
            first: true
            label: Tr.tr("Prefix")
            subtext: Tr.tr("Start a search with this to look for files, empty turns it off")
            value: GlobalConfig.launcher.filePrefix
            placeholderText: Tr.trCtx("Off", "launcher prefix disabled")
            maximumLength: 2
            smallField: true
            validate: /^[^a-zA-Z0-9\s]{1,2}$/
            onEditingFinished: value => {
                if (!value || field.valid)
                    GlobalConfig.launcher.filePrefix = value;
            }
        }

        SelectRow {
            label: Tr.tr("Backend")
            subtext: GlobalConfig.launcher.fileSearch.backend === "plocate" ? Tr.tr("Instant, but only finds files indexed by updatedb") : Tr.tr("Walks the folder live and respects .gitignore")
            menuItems: root.fileBackendItems
            active: root.fileBackendItems[Math.max(0, root.fileBackendValues.indexOf(GlobalConfig.launcher.fileSearch.backend))]
            onSelected: item => GlobalConfig.launcher.fileSearch.backend = root.fileBackendValues[root.fileBackendItems.indexOf(item)]
        }

        TextFieldRow {
            label: Tr.tr("Search folder")
            subtext: Tr.tr("Only files under this folder are shown")
            value: GlobalConfig.launcher.fileSearch.root
            placeholderText: "~"
            onEditingFinished: value => GlobalConfig.launcher.fileSearch.root = value || "~"
        }

        ToggleRow {
            text: Tr.tr("Include hidden files")
            subtext: Tr.tr("Search dotfiles and hidden folders too")
            checked: GlobalConfig.launcher.fileSearch.hidden
            onToggled: GlobalConfig.launcher.fileSearch.hidden = checked
        }

        StepperRow {
            last: true
            label: Tr.tr("Max results")
            subtext: Tr.tr("Number of files listed per search")
            value: GlobalConfig.launcher.fileSearch.maxResults
            from: 5
            to: 200
            stepSize: 5
            onMoved: v => GlobalConfig.launcher.fileSearch.maxResults = Math.round(v)
        }
    }
}
