pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.effects
import qs.services

Item {
    id: root

    required property ShellScreen screen

    // Presets trade detail for workspace count; "custom" uses the individual options
    readonly property var presets: ({
            detailed: {
                rows: 1,
                columns: 3,
                previewMode: "live",
                showWindowTitles: true
            },
            balanced: {
                rows: 2,
                columns: 3,
                previewMode: "live",
                showWindowTitles: false
            },
            compact: {
                rows: 2,
                columns: 4,
                previewMode: "icons",
                showWindowTitles: false
            },
            dense: {
                rows: 3,
                columns: 5,
                previewMode: "minimal",
                showWindowTitles: false
            }
        })
    readonly property var preset: presets[Config.overview.preset] ?? null
    readonly property int rows: Math.max(1, preset?.rows ?? Config.overview.rows)
    readonly property int columns: Math.max(1, preset?.columns ?? Config.overview.columns)
    readonly property string previewMode: preset?.previewMode ?? Config.overview.previewMode
    readonly property bool showTitles: preset?.showWindowTitles ?? Config.overview.showWindowTitles
    readonly property bool showNumbers: Config.overview.showWorkspaceNumbers
    readonly property int perPage: rows * columns

    readonly property HyprlandMonitor monitor: Hypr.monitorFor(screen)
    readonly property int activeWsId: monitor?.activeWorkspace?.id ?? Hypr.activeWsId
    property int page: Math.max(0, Math.floor((activeWsId - 1) / perPage))
    property int selectedWsId: activeWsId

    readonly property list<int> workspaceIds: {
        if (Config.overview.showEmpty)
            return Array.from({
                length: perPage
            }, (_, i) => page * perPage + i + 1);

        const occupied = Hypr.workspaces.values.filter(w => w.id > 0 && (w.toplevels.values.length > 0 || w.id === activeWsId)).map(w => w.id).sort((a, b) => a - b);
        return occupied.slice(page * perPage, (page + 1) * perPage);
    }
    readonly property int pageCount: Config.overview.showEmpty ? Math.max(page + 1, Math.ceil(Math.max(...Hypr.workspaces.values.map(w => w.id), 1) / perPage)) : Math.max(1, Math.ceil(Hypr.workspaces.values.filter(w => w.id > 0).length / perPage))

    // Tiles keep the screen's aspect ratio and fit inside the usable area
    readonly property real spacing: Tokens.spacing.large
    readonly property real aspect: screen.width / Math.max(1, screen.height)
    readonly property real tileWidth: Math.floor(Math.min((screen.width * Config.overview.maxWidth - spacing * (columns - 1) - Tokens.padding.large * 2) / columns, ((screen.height * 0.85 - spacing * (rows - 1) - Tokens.padding.large * 2) / rows) * aspect))
    readonly property real tileHeight: Math.floor(tileWidth / aspect)

    property string filter
    property HyprlandToplevel dragging
    property Item dropTarget

    signal closeRequested

    function focusWorkspace(id: int): void {
        Hypr.focusWorkspace(id);
        closeRequested();
    }

    function focusWindow(toplevel: HyprlandToplevel): void {
        const addr = `address:0x${toplevel.address}`;
        Hypr.dispatch(Hypr.usingLua ? `hl.dsp.focus({ window = "${addr}" })` : `focuswindow ${addr}`);
        closeRequested();
    }

    function closeWindow(toplevel: HyprlandToplevel): void {
        const addr = `address:0x${toplevel.address}`;
        Hypr.dispatch(Hypr.usingLua ? `hl.dsp.window.close({ window = "${addr}" })` : `closewindow ${addr}`);
    }

    function moveWindow(toplevel: HyprlandToplevel, wsId: int): void {
        if (toplevel.workspace?.id === wsId)
            return;
        const addr = `address:0x${toplevel.address}`;
        Hypr.dispatch(Hypr.usingLua ? `hl.dsp.window.move({ window = "${addr}", workspace = "${wsId}", follow = false })` : `movetoworkspacesilent ${wsId},${addr}`);
    }

    function updateDrag(x: real, y: real): void {
        dragProxy.x = x - dragProxy.width / 2;
        dragProxy.y = y - dragProxy.height / 2;
        dropTarget = tileAt(x, y);
    }

    function endDrag(): void {
        if (dragging && dropTarget)
            moveWindow(dragging, (dropTarget as WorkspaceTile).wsId);
        dragging = null;
        dropTarget = null;
    }

    function matches(toplevel: HyprlandToplevel): bool {
        if (!filter)
            return true;
        const f = filter.toLowerCase();
        return (toplevel.title ?? "").toLowerCase().includes(f) || (toplevel.lastIpcObject.class ?? "").toLowerCase().includes(f);
    }

    function tileAt(x: real, y: real): Item {
        for (let i = 0; i < tiles.count; i++) {
            const tile = tiles.itemAt(i);
            const p = tile.mapFromItem(root, x, y);
            if (tile.contains(p))
                return tile;
        }
        return null;
    }

    function moveSelection(dx: int, dy: int): void {
        const index = workspaceIds.indexOf(selectedWsId);
        if (index < 0) {
            selectedWsId = workspaceIds[0] ?? selectedWsId;
            return;
        }
        const col = index % columns + dx;
        const row = Math.floor(index / columns) + dy;
        if (col < 0 || col >= columns) {
            // Step onto the neighbouring page when walking off the side
            const next = page + (col < 0 ? -1 : 1);
            if (next >= 0 && next < pageCount) {
                page = next;
                selectedWsId = workspaceIds[Math.min(workspaceIds.length - 1, row * columns + (col < 0 ? columns - 1 : 0))] ?? selectedWsId;
            }
            return;
        }
        const target = workspaceIds[Math.max(0, Math.min(workspaceIds.length - 1, row * columns + col))];
        if (target !== undefined)
            selectedWsId = target;
    }

    focus: true
    Keys.onPressed: event => {
        const k = event.key;
        if (k === Qt.Key_Escape) {
            if (filter)
                filter = "";
            else
                closeRequested();
        } else if (k === Qt.Key_Left || (k === Qt.Key_H && !filter)) {
            moveSelection(-1, 0);
        } else if (k === Qt.Key_Right || (k === Qt.Key_L && !filter)) {
            moveSelection(1, 0);
        } else if (k === Qt.Key_Up || (k === Qt.Key_K && !filter)) {
            moveSelection(0, -1);
        } else if (k === Qt.Key_Down || (k === Qt.Key_J && !filter)) {
            moveSelection(0, 1);
        } else if (k === Qt.Key_PageUp) {
            page = Math.max(0, page - 1);
        } else if (k === Qt.Key_PageDown) {
            page = Math.min(pageCount - 1, page + 1);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            // With a filter, Enter jumps to the first matching window
            const match = filter ? Hypr.toplevels.values.find(t => t.workspace?.id > 0 && matches(t)) : null;
            if (match)
                focusWindow(match);
            else
                focusWorkspace(selectedWsId);
        } else if (k === Qt.Key_Backspace) {
            filter = filter.slice(0, -1);
        } else if (k >= Qt.Key_1 && k <= Qt.Key_9 && !filter) {
            focusWorkspace(k - Qt.Key_0);
        } else if (event.text && /\S/.test(event.text) && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            filter += event.text;
        } else {
            return;
        }
        event.accepted = true;
    }

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        Hyprland.refreshMonitors();
        forceActiveFocus();
    }

    StyledRect {
        anchors.fill: parent
        color: Colours.palette.m3scrim
        opacity: 0
        Component.onCompleted: opacity = 0.7

        Behavior on opacity {
            Anim {
                type: Anim.DefaultEffects
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.closeRequested()
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0)
                root.page = Math.max(0, root.page - 1);
            else if (wheel.angleDelta.y < 0)
                root.page = Math.min(root.pageCount - 1, root.page + 1);
        }
    }

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: Tokens.spacing.large

        scale: 0.94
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

        // Filter chip and page dots
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: filterChip.implicitHeight
            spacing: Tokens.spacing.medium

            StyledRect {
                id: filterChip

                visible: !!root.filter
                implicitWidth: filterRow.implicitWidth + Tokens.padding.large * 2
                implicitHeight: filterRow.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: Colours.palette.m3secondaryContainer

                RowLayout {
                    id: filterRow

                    anchors.centerIn: parent
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        text: "search"
                        color: Colours.palette.m3onSecondaryContainer
                    }

                    StyledText {
                        text: root.filter
                        color: Colours.palette.m3onSecondaryContainer
                    }
                }
            }

            Repeater {
                model: root.pageCount > 1 ? root.pageCount : 0

                StyledRect {
                    required property int index

                    implicitWidth: index === root.page ? Tokens.padding.large * 2 : Tokens.padding.small * 1.5
                    implicitHeight: Tokens.padding.small * 1.5
                    radius: Tokens.rounding.full
                    color: index === root.page ? Colours.palette.m3primary : Colours.palette.m3outlineVariant

                    Behavior on implicitWidth {
                        Anim {}
                    }
                }
            }
        }

        StyledRect {
            implicitWidth: grid.implicitWidth + Tokens.padding.large * 2
            implicitHeight: grid.implicitHeight + Tokens.padding.large * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.palette.m3surface

            Elevation {
                anchors.fill: parent
                radius: parent.radius
                z: -1
                level: 3
            }

            GridLayout {
                id: grid

                anchors.centerIn: parent
                columns: root.columns
                rowSpacing: root.spacing
                columnSpacing: root.spacing

                Repeater {
                    id: tiles

                    model: root.workspaceIds

                    WorkspaceTile {
                        overview: root
                    }
                }
            }
        }

        // On a pill so it stays readable over whatever is behind the scrim
        StyledRect {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: hint.implicitWidth + Tokens.padding.large * 2
            implicitHeight: hint.implicitHeight + Tokens.padding.small * 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3surfaceContainer

            StyledText {
                id: hint

                anchors.centerIn: parent
                text: Tr.tr("Click to switch, drag windows between workspaces, middle click to close, type to filter")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.medium
            }
        }
    }

    // Follows the cursor while a window is being dragged
    StyledRect {
        id: dragProxy

        visible: !!root.dragging
        width: Math.min(root.tileWidth * 0.5, 220)
        height: width * 0.6
        radius: Tokens.rounding.medium
        color: Colours.palette.m3primaryContainer
        opacity: 0.9
        z: 10

        AppIcon {
            anchors.centerIn: parent
            toplevel: root.dragging
            size: parent.height * 0.5
        }
    }
}
