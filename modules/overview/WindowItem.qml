pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property var overview
    required property var tile
    required property HyprlandToplevel modelData
    readonly property HyprlandToplevel toplevel: modelData

    readonly property var ipc: toplevel.lastIpcObject
    readonly property var monitorIpc: tile.monitorIpc
    readonly property string mode: overview.previewMode
    readonly property bool matched: overview.matches(toplevel)

    property point pressPos
    property bool dragging

    x: tile.mapX((ipc.at?.[0] ?? 0) - (monitorIpc?.x ?? 0))
    y: tile.mapY((ipc.at?.[1] ?? 0) - (monitorIpc?.y ?? 0))
    width: Math.max(8, (ipc.size?.[0] ?? 0) * tile.contentScale)
    height: Math.max(8, (ipc.size?.[1] ?? 0) * tile.contentScale)
    z: ipc.floating ? 1 : 0

    radius: Tokens.rounding.small
    color: Colours.tPalette.m3surfaceContainerHighest
    opacity: dragging ? 0.3 : matched ? 1 : 0.25

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    HoverHandler {
        id: hover
    }

    // Only previews need the rounded mask; icon modes stay plain rects so dense grids stay cheap
    Loader {
        anchors.fill: parent
        active: root.mode === "live" || root.mode === "static"
        asynchronous: true

        sourceComponent: ClipRect {
            radius: root.radius

            ScreencopyView {
                anchors.fill: parent
                captureSource: root.toplevel.wayland
                live: root.mode === "live"
                constraintSize: Qt.size(root.width, root.height)
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        width: parent.width - Tokens.padding.small * 2
        spacing: Tokens.spacing.extraSmall
        // Live previews only get an icon badge; the other modes are built from icons
        visible: root.mode === "icons" || root.mode === "minimal" || root.overview.showTitles

        AppIcon {
            Layout.alignment: Qt.AlignHCenter
            visible: root.mode === "icons" || root.mode === "minimal"
            toplevel: root.toplevel
            size: Math.min(root.width, root.height) * (root.mode === "minimal" ? 0.5 : 0.35)
        }

        StyledText {
            Layout.fillWidth: true
            visible: root.overview.showTitles || (root.mode === "icons" && root.height > 60)
            horizontalAlignment: Text.AlignHCenter
            text: root.toplevel.title
            font: Tokens.font.label.small
            elide: Text.ElideRight
            style: Text.Outline
            styleColor: Qt.alpha(Colours.palette.m3surface, 0.7)
        }
    }

    AppIcon {
        visible: root.mode === "live" || root.mode === "static"
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Tokens.padding.extraSmall
        toplevel: root.toplevel
        size: Math.min(28, Math.min(root.width, root.height) * 0.3)
    }

    // Hover outline, drawn over the preview
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: root.radius
        border.width: hover.hovered ? 2 : 0
        border.color: Colours.palette.m3primary
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        preventStealing: true

        onPressed: mouse => root.pressPos = Qt.point(mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (!(mouse.buttons & Qt.LeftButton))
                return;
            if (!root.dragging && Math.hypot(mouse.x - root.pressPos.x, mouse.y - root.pressPos.y) > 8) {
                root.dragging = true;
                root.overview.dragging = root.toplevel;
            }
            if (root.dragging) {
                const p = mapToItem(root.overview, mouse.x, mouse.y);
                root.overview.updateDrag(p.x, p.y);
            }
        }
        onReleased: mouse => {
            if (root.dragging) {
                root.dragging = false;
                root.overview.endDrag();
            } else if (mouse.button === Qt.MiddleButton) {
                root.overview.closeWindow(root.toplevel);
            } else {
                root.overview.focusWindow(root.toplevel);
            }
        }
    }
}
