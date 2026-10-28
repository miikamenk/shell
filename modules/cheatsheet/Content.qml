pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.components.effects
import qs.services

Item {
    id: root

    property list<var> binds: []
    property bool showAll

    readonly property var mods: [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]]
    readonly property var keyNames: ({
            Return: "Enter",
            Apostrophe: "'",
            Period: ".",
            Comma: ",",
            Slash: "/",
            Backslash: "\\",
            Plus: "+",
            Minus: "-",
            Equal: "=",
            BracketLeft: "[",
            BracketRight: "]",
            Semicolon: ";",
            Grave: "`",
            Page_Up: "PgUp",
            Page_Down: "PgDn",
            Escape: "Esc",
            Delete: "Del",
            Space: "Space",
            "mouse:272": "LMB",
            "mouse:273": "RMB",
            "mouse:274": "MMB",
            mouse_up: "Scroll ↑",
            mouse_down: "Scroll ↓",
            SUPER_L: "Super",
            SUPER_R: "Super"
        })

    readonly property list<var> groups: {
        const search = searchField.text.trim().toLowerCase();
        const filtered = binds.filter(b => (showAll || b.described) && (!search || b.desc.toLowerCase().includes(search) || b.keys.join(" ").toLowerCase().includes(search)));

        const byGroup = new Map();
        for (const b of filtered) {
            if (!byGroup.has(b.group))
                byGroup.set(b.group, []);
            byGroup.get(b.group).push(b);
        }
        return [...byGroup.entries()].map(([name, items]) => ({
                    name,
                    items
                })).sort((a, b) => b.items.length - a.items.length);
    }

    readonly property int columnCount: Math.max(1, Math.min(4, Math.floor(card.width / 420)))
    // Greedy masonry: each group goes in the currently shortest column
    readonly property list<var> columns: {
        const cols = Array.from({
            length: columnCount
        }, () => ({
                    height: 0,
                    groups: []
                }));
        for (const g of groups) {
            const col = cols.reduce((a, b) => b.height < a.height ? b : a);
            col.groups.push(g);
            col.height += g.items.length + 2;
        }
        return cols.map(c => c.groups);
    }

    signal closeRequested

    function keysFor(bind: var): list<string> {
        const keys = mods.filter(([bit]) => bind.modmask & bit).map(([, name]) => name);
        keys.push(keyNames[bind.key] ?? bind.key.replace(/^XF86/, ""));
        return keys;
    }

    function groupFor(desc: string): string {
        const colon = desc.indexOf(": ");
        if (colon > 0 && colon < 24)
            return desc.slice(0, colon);

        const d = desc.toLowerCase();
        if (/workspace/.test(d))
            return Tr.tr("Workspace");
        if (/window|column|floating|split|focus/.test(d))
            return Tr.tr("Window");
        if (/snip|screenshot|record|lens|ocr|recognition|colou?r/.test(d))
            return Tr.tr("Utilities");
        if (/launcher|sidebar|utilities|dashboard|panels|bar|nexus|session|notification|clipboard|emoji|wallpaper|light\/dark|cheatsheet|overview/.test(d))
            return Tr.tr("Shell");
        if (/browser|editor|terminal|ocr|transcribe/.test(d))
            return Tr.tr("App");
        return Tr.tr("Other");
    }

    function parse(json: string): list<var> {
        const raw = JSON.parse(json).filter(b => !b.release || b.has_description);
        const entries = raw.map(b => {
            const described = b.has_description && !!b.description;
            const fullDesc = described ? b.description : `${b.dispatcher === "__lua" ? Tr.tr("Lua action") : b.dispatcher} ${b.arg}`.trim();
            const group = described ? groupFor(fullDesc) : Tr.tr("Undescribed");
            const colon = fullDesc.indexOf(": ");
            return {
                desc: described && colon > 0 && colon < 24 ? fullDesc.slice(colon + 2) : fullDesc,
                group,
                keys: keysFor(b),
                modmask: b.modmask,
                key: b.key,
                described
            };
        });

        // Collapse runs like "Focus 1" ... "Focus 10" on 1-0 into a single row
        const merged = [];
        const runs = new Map();
        for (const e of entries) {
            const pattern = e.desc.replace(/\d+/, "#");
            if (pattern !== e.desc && /^\d$/.test(e.key)) {
                const id = `${e.group}|${e.modmask}|${pattern}`;
                if (runs.has(id)) {
                    runs.get(id).count++;
                    continue;
                }
                const run = Object.assign({}, e, {
                    pattern,
                    count: 1
                });
                runs.set(id, run);
                merged.push(run);
            } else {
                merged.push(e);
            }
        }
        for (const r of runs.values()) {
            if (r.count > 2) {
                r.desc = r.pattern.replace("#", "1–10");
                r.keys = [...r.keys.slice(0, -1), "1–0"];
            }
        }
        return merged;
    }

    focus: true
    Keys.onEscapePressed: closeRequested()

    Component.onCompleted: bindsProc.running = true

    Process {
        id: bindsProc

        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.binds = root.parse(text)
        }
    }

    StyledRect {
        anchors.fill: parent
        color: Colours.palette.m3scrim
        opacity: 0
        Component.onCompleted: opacity = 0.5

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.closeRequested()
    }

    StyledRect {
        id: card

        anchors.centerIn: parent
        width: Math.min(parent.width - Tokens.padding.extraLargeIncreased * 2, 1800)
        height: Math.min(parent.height - Tokens.padding.extraLargeIncreased * 2, layout.implicitHeight + Tokens.padding.large * 3)

        radius: Tokens.rounding.extraLarge
        color: Colours.palette.m3surfaceContainer

        scale: 0.95
        opacity: 0
        Component.onCompleted: {
            scale = 1;
            opacity = 1;
        }

        Behavior on scale {
            Anim {
                type: Anim.FastSpatial
            }
        }

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }

        Elevation {
            anchors.fill: parent
            radius: parent.radius
            z: -1
            level: 3
        }

        // Keep clicks on the card from closing it
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: layout

            anchors.fill: parent
            anchors.margins: Tokens.padding.large * 1.5
            spacing: Tokens.spacing.large

            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spacing.medium

                MaterialIcon {
                    text: "keyboard"
                    color: Colours.palette.m3primary
                    fontStyle: Tokens.font.icon.extraLarge
                }

                StyledText {
                    text: Tr.tr("Keybinds")
                    font: Tokens.font.title.builders.medium.weight(Font.DemiBold).build()
                }

                Item {
                    Layout.fillWidth: true
                }

                SearchBar {
                    id: searchField

                    Layout.preferredWidth: Math.min(420, card.width / 3)
                    placeholderText: Tr.tr("Filter keybinds")
                    focus: true

                    Keys.onEscapePressed: root.closeRequested()
                    Component.onCompleted: forceActiveFocus()
                }

                StyledText {
                    text: Tr.tr("Show all")
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.large
                }

                StyledSwitch {
                    checked: root.showAll
                    onToggled: root.showAll = checked
                }
            }

            StyledFlickable {
                id: flick

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: columnsRow.implicitHeight

                contentHeight: columnsRow.implicitHeight
                clip: true

                RowLayout {
                    id: columnsRow

                    width: flick.width
                    spacing: Tokens.spacing.large

                    Repeater {
                        model: root.columns

                        ColumnLayout {
                            id: column

                            required property var modelData

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.alignment: Qt.AlignTop
                            spacing: Tokens.spacing.large

                            Repeater {
                                model: column.modelData

                                Group {}
                            }
                        }
                    }
                }

                StyledScrollBar.vertical: StyledScrollBar {
                    flickable: flick
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                visible: root.groups.length === 0 && root.binds.length > 0
                text: Tr.tr("No keybinds match")
                color: Colours.palette.m3outline
                font: Tokens.font.body.large
            }
        }
    }

    component Group: ColumnLayout {
        id: group

        required property var modelData

        Layout.fillWidth: true
        spacing: Tokens.spacing.extraSmall

        StyledText {
            Layout.bottomMargin: Tokens.spacing.extraSmall
            text: group.modelData.name
            color: Colours.palette.m3primary
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        Repeater {
            model: group.modelData.items

            RowLayout {
                id: bindRow

                required property var modelData

                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                StyledText {
                    Layout.fillWidth: true
                    text: bindRow.modelData.desc
                    color: bindRow.modelData.described ? Colours.palette.m3onSurface : Colours.palette.m3outline
                    font: Tokens.font.body.small
                    elide: Text.ElideRight
                }

                Repeater {
                    model: bindRow.modelData.keys

                    StyledRect {
                        id: keycap

                        required property string modelData

                        implicitWidth: Math.max(implicitHeight, capText.implicitWidth + Tokens.padding.medium * 2)
                        implicitHeight: capText.implicitHeight + Tokens.padding.extraSmall * 2
                        radius: Tokens.rounding.small
                        color: Colours.tPalette.m3surfaceContainerHighest

                        StyledText {
                            id: capText

                            anchors.centerIn: parent
                            text: keycap.modelData
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.mono.small
                        }
                    }
                }
            }
        }
    }
}
