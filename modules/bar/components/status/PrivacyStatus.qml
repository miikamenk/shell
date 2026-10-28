import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Mic, camera and screen-share indicators that only take space while in use
StyledRect {
    id: root

    readonly property list<var> active: [
        {
            icon: "mic",
            on: Privacy.micInUse
        },
        {
            icon: "videocam",
            on: Privacy.cameraInUse
        },
        {
            icon: "screen_share",
            on: Privacy.screenInUse
        }
    ].filter(i => i.on)

    implicitWidth: Tokens.sizes.bar.innerWidth - Tokens.padding.small * 2
    implicitHeight: Privacy.anyInUse ? column.implicitHeight + Tokens.padding.small * 2 : 0
    radius: Tokens.rounding.full
    color: Colours.palette.m3errorContainer
    opacity: Privacy.anyInUse ? 1 : 0
    clip: true

    Behavior on implicitHeight {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    ColumnLayout {
        id: column

        anchors.centerIn: parent
        spacing: Tokens.spacing.extraSmall

        Repeater {
            model: root.active

            MaterialIcon {
                required property var modelData

                Layout.alignment: Qt.AlignHCenter
                text: modelData.icon
                color: Colours.palette.m3onErrorContainer
                fontStyle: Tokens.font.icon.small
                fill: 1
            }
        }
    }
}
