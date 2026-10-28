pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.services

ColumnLayout {
    id: root

    spacing: Tokens.spacing.small

    StyledText {
        visible: !Privacy.anyInUse
        text: Tr.tr("Nothing is using your mic, camera or screen")
    }

    Section {
        icon: "mic"
        title: Tr.tr("Microphone")
        nodes: Privacy.micStreams
    }

    Section {
        icon: "videocam"
        title: Tr.tr("Camera")
        nodes: Privacy.cameraStreams
    }

    Section {
        icon: "screen_share"
        title: Tr.tr("Screen sharing")
        nodes: Privacy.screenShares
    }

    component Section: ColumnLayout {
        id: section

        required property string icon
        required property string title
        required property list<PwNode> nodes

        visible: nodes.length > 0
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: section.icon
                color: Colours.palette.m3error
                fill: 1
            }

            StyledText {
                text: section.title
                font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
            }
        }

        Repeater {
            model: section.nodes

            StyledText {
                required property PwNode modelData

                Layout.leftMargin: Tokens.font.icon.medium.pointSize * 1.6
                // Screencasts have no app name, so say who's capturing generically
                text: section.nodes === Privacy.screenShares ? Tr.tr("Screen is being shared") : Privacy.appName(modelData)
                color: Colours.palette.m3onSurfaceVariant
            }
        }
    }
}
