import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.utils

// Mute button and volume slider for one PipeWire node
RowLayout {
    id: slider

    required property PwNode node
    readonly property bool muted: node?.audio?.muted ?? false

    spacing: Tokens.spacing.extraSmall

    IconButton {
        icon: Icons.getVolumeIcon(slider.node?.audio?.volume ?? 0, slider.muted)
        type: IconButton.Text
        padding: Tokens.padding.extraSmall
        onClicked: Audio.toggleNodeMuted(slider.node)
    }

    CustomMouseArea {
        Layout.fillWidth: true
        implicitHeight: Tokens.padding.medium * 2.5

        onWheel: event => {
            const step = GlobalConfig.services.audioIncrement;
            const volume = slider.node?.audio?.volume ?? 0;
            if (event.angleDelta.y > 0)
                Audio.setNodeVolume(slider.node, volume + step);
            else if (event.angleDelta.y < 0)
                Audio.setNodeVolume(slider.node, volume - step);
        }

        StyledSlider {
            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: parent.implicitHeight
            opacity: slider.muted ? 0.5 : 1

            value: slider.node?.audio?.volume ?? 0
            onInteraction: value => Audio.setNodeVolume(slider.node, value)
        }
    }
}
