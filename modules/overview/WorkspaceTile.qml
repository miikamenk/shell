pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property var overview
    required property int modelData
    readonly property int wsId: modelData

    readonly property HyprlandWorkspace workspace: Hypr.workspaces.values.find(w => w.id === wsId) ?? null
    // Windows are laid out relative to the monitor the workspace lives on
    readonly property var monitorIpc: (workspace?.monitor ?? overview.monitor)?.lastIpcObject ?? null
    readonly property real monitorWidth: monitorIpc ? monitorIpc.width / (monitorIpc.scale || 1) : overview.screen.width
    readonly property real monitorHeight: monitorIpc ? monitorIpc.height / (monitorIpc.scale || 1) : overview.screen.height
    readonly property list<HyprlandToplevel> toplevels: Hypr.toplevelsForWs(wsId)

    // The area shown is the monitor plus any windows past its edges (scrolling layouts put
    // off-screen columns there), scaled down to fit the tile
    readonly property rect bounds: {
        const mx = monitorIpc?.x ?? 0;
        const my = monitorIpc?.y ?? 0;
        let x1 = 0, y1 = 0, x2 = monitorWidth, y2 = monitorHeight;
        for (const t of toplevels) {
            const ipc = t.lastIpcObject;
            if (!ipc.at || !ipc.size)
                continue;
            x1 = Math.min(x1, ipc.at[0] - mx);
            y1 = Math.min(y1, ipc.at[1] - my);
            x2 = Math.max(x2, ipc.at[0] - mx + ipc.size[0]);
            y2 = Math.max(y2, ipc.at[1] - my + ipc.size[1]);
        }
        return Qt.rect(x1, y1, x2 - x1, y2 - y1);
    }
    readonly property bool spills: bounds.width > monitorWidth + 1 || bounds.height > monitorHeight + 1
    readonly property real inset: spills ? Tokens.padding.small : 0
    readonly property real contentScale: Math.min((width - inset * 2) / Math.max(1, bounds.width), (height - inset * 2) / Math.max(1, bounds.height))
    readonly property real offsetX: (width - bounds.width * contentScale) / 2 - bounds.x * contentScale
    readonly property real offsetY: (height - bounds.height * contentScale) / 2 - bounds.y * contentScale

    readonly property bool isActive: overview.activeWsId === wsId
    readonly property bool isSelected: overview.selectedWsId === wsId
    readonly property bool isDropTarget: overview.dropTarget === root

    // Maps a point relative to the monitor's origin into tile coordinates
    function mapX(x: real): real {
        return offsetX + x * contentScale;
    }

    function mapY(y: real): real {
        return offsetY + y * contentScale;
    }

    implicitWidth: overview.tileWidth
    implicitHeight: overview.tileHeight

    radius: Tokens.rounding.large
    color: isDropTarget ? Colours.palette.m3secondaryContainer : Colours.tPalette.m3surfaceContainer
    border.width: isActive || isSelected ? 2 : 0
    border.color: isSelected ? Colours.palette.m3primary : Colours.palette.m3outline

    StateLayer {
        radius: root.radius
        onClicked: root.overview.focusWorkspace(root.wsId)
    }

    // Outline of the visible screen area when windows spill past it
    Rectangle {
        visible: root.spills
        x: root.mapX(0)
        y: root.mapY(0)
        width: root.monitorWidth * root.contentScale
        height: root.monitorHeight * root.contentScale
        radius: Tokens.rounding.small
        color: Qt.alpha(Colours.palette.m3onSurface, 0.04)
        border.width: 1
        border.color: Colours.palette.m3outlineVariant
    }

    Item {
        anchors.fill: parent
        clip: true

        Repeater {
            model: root.toplevels

            WindowItem {
                overview: root.overview
                tile: root
            }
        }
    }

    StyledText {
        visible: root.overview.showNumbers
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.small
        text: root.workspace?.name || root.wsId
        color: root.isActive ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
        font: Tokens.font.label.large
        style: Text.Outline
        styleColor: Qt.alpha(Colours.palette.m3surface, 0.6)
    }
}
