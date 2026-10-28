pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var modelData
    required property int index

    readonly property bool isImage: modelData?.isImage ?? false
    readonly property bool showImage: isImage && GlobalConfig.picker.imagePreviews
    readonly property string thumbPath: isImage ? Clipboard.thumbnail(modelData) : ""
    property bool thumbReady

    signal activated(paste: bool)

    function loadThumb(): void {
        thumbReady = false;
        if (showImage && thumbPath)
            thumbProc.running = true;
    }

    onThumbPathChanged: loadThumb()
    onShowImageChanged: loadThumb()
    ListView.onReused: loadThumb()
    Component.onCompleted: loadThumb()

    implicitHeight: showImage ? Tokens.sizes.launcher.itemHeight * 2 : Tokens.sizes.launcher.itemHeight

    anchors.left: parent?.left
    anchors.right: parent?.right

    HoverHandler {
        id: hover
    }

    StateLayer {
        radius: Tokens.rounding.large
        onClicked: root.activated(false)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.padding.medium
        anchors.rightMargin: Tokens.padding.medium
        anchors.topMargin: Tokens.padding.small
        anchors.bottomMargin: Tokens.padding.small
        spacing: Tokens.spacing.medium

        StyledRect {
            Layout.preferredWidth: root.showImage ? Math.min(parent.height * 1.6, parent.height * (root.modelData.imageWidth / Math.max(1, root.modelData.imageHeight))) : Tokens.font.icon.extraLarge.pointSize * 1.6
            Layout.preferredHeight: root.showImage ? parent.height : Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter

            radius: Tokens.rounding.medium
            color: Colours.tPalette.m3surfaceContainerHighest
            clip: true

            MaterialIcon {
                anchors.centerIn: parent
                visible: !thumb.visible
                text: root.modelData?.pinned ? "push_pin" : root.isImage ? "image" : "notes"
                color: Colours.palette.m3onSurfaceVariant
                fontStyle: Tokens.font.icon.large
            }

            Image {
                id: thumb

                anchors.fill: parent
                visible: status === Image.Ready
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.height: height * 2
                source: root.showImage && root.thumbReady ? `file://${root.thumbPath}` : ""
                cache: false
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter

            text: root.modelData?.text.replace(/\s+/g, " ") ?? ""
            color: root.isImage ? Colours.palette.m3onSurfaceVariant : Colours.palette.m3onSurface
            font: Tokens.font.body.small
            elide: Text.ElideRight
            maximumLineCount: 2
            wrapMode: Text.WrapAnywhere
        }

        IconButton {
            visible: !root.isImage && (hover.hovered || root.modelData?.pinned)
            icon: "push_pin"
            type: IconButton.Text
            checked: root.modelData?.pinned ?? false
            isToggle: true
            onClicked: Clipboard.togglePin(root.modelData)
        }

        IconButton {
            visible: hover.hovered
            icon: "delete"
            type: IconButton.Text
            onClicked: Clipboard.remove(root.modelData)
        }
    }

    Process {
        id: thumbProc

        command: ["sh", "-c", `f="$1"; [ -s "$f" ] || { mkdir -p "\${f%/*}" && cliphist decode "$2" > "$f"; }`, "sh", root.thumbPath, root.modelData?.id ?? ""]
        onExited: code => root.thumbReady = code === 0
    }
}
