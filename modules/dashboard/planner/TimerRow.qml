import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    required property var modelData

    readonly property real timeLeft: Timers.timerLeft(modelData)
    readonly property bool running: modelData.endsAt > 0
    readonly property bool done: !running && timeLeft <= 0

    implicitWidth: ListView.view?.width ?? 0
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    radius: Tokens.rounding.large
    color: done ? Colours.palette.m3tertiaryContainer : Colours.tPalette.m3surfaceContainerHigh

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Tokens.padding.medium
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.modelData.name
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.label.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    text: Timers.format(root.timeLeft, false)
                    color: root.done ? Colours.palette.m3onTertiaryContainer : Colours.palette.m3onSurface
                    font: Tokens.font.mono.builders.medium.scale(1.4).build()
                }
            }

            IconButton {
                icon: root.done ? "replay" : root.running ? "pause" : "play_arrow"
                type: IconButton.Tonal
                onClicked: root.done ? Timers.resetTimer(root.modelData.id) : Timers.toggleTimer(root.modelData.id)
            }

            IconButton {
                visible: !root.done && !root.running && root.timeLeft !== root.modelData.duration
                icon: "replay"
                type: IconButton.Text
                onClicked: Timers.resetTimer(root.modelData.id)
            }

            IconButton {
                icon: "close"
                type: IconButton.Text
                onClicked: Timers.removeTimer(root.modelData.id)
            }
        }

        StyledProgressBar {
            Layout.fillWidth: true
            value: root.modelData.duration > 0 ? 1 - root.timeLeft / root.modelData.duration : 0
        }
    }
}
