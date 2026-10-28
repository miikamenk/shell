pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.utils

Item {
    id: root

    required property PopoutState popouts

    implicitWidth: Math.round(Tokens.sizes.bar.audioWidth * 1.35)
    implicitHeight: layout.implicitHeight + Tokens.padding.medium * 2

    ButtonGroup {
        id: sinks
    }

    ButtonGroup {
        id: sources
    }

    // Output choices for the per-app menus
    Variants {
        id: sinkItems

        model: Audio.sinks

        MenuItem {
            required property PwNode modelData

            text: modelData.description || modelData.name
            icon: "speaker"
            value: modelData
        }
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        StyledText {
            text: Tr.trCtx("Output devices", "audio output devices")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        Repeater {
            model: Audio.sinks

            RowLayout {
                id: sinkRow

                required property PwNode modelData

                Layout.fillWidth: true
                spacing: Tokens.spacing.small

                StyledRadioButton {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    ButtonGroup.group: sinks
                    checked: Audio.sink?.id === sinkRow.modelData.id
                    onClicked: Audio.setAudioSink(sinkRow.modelData)
                    text: sinkRow.modelData.description || sinkRow.modelData.name
                }

                VolumeSlider {
                    Layout.preferredWidth: root.implicitWidth * 0.32
                    node: sinkRow.modelData
                }
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.medium
            text: Tr.trCtx("Input device", "audio input device")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        Repeater {
            model: Audio.sources

            StyledRadioButton {
                required property PwNode modelData

                Layout.fillWidth: true
                ButtonGroup.group: sources
                checked: Audio.source?.id === modelData.id
                onClicked: Audio.setAudioSource(modelData)
                text: modelData.description
            }
        }

        StyledText {
            Layout.topMargin: Tokens.spacing.medium
            visible: Audio.playbackStreams.length > 0
            text: Tr.tr("Applications")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        Repeater {
            model: Audio.playbackStreams

            ColumnLayout {
                id: appRow

                required property PwNode modelData
                readonly property PwNode target: Audio.streamTarget(modelData)

                Layout.fillWidth: true
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconImage {
                        implicitSize: Tokens.font.icon.medium.pointSize * 1.4
                        source: Quickshell.iconPath(appRow.modelData.properties["application.icon-name"] ?? appRow.modelData.properties["application.process.binary"] ?? "", "audio-x-generic")
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: Audio.getStreamName(appRow.modelData)
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }

                    StyledRect {
                        id: outputChip

                        implicitWidth: Math.min(chipRow.implicitWidth + Tokens.padding.medium * 2, root.implicitWidth * 0.45)
                        implicitHeight: chipRow.implicitHeight + Tokens.padding.extraSmall * 2
                        radius: Tokens.rounding.full
                        color: Colours.tPalette.m3surfaceContainerHighest

                        StateLayer {
                            radius: Tokens.rounding.full
                            onClicked: outputMenu.expanded = !outputMenu.expanded
                        }

                        RowLayout {
                            id: chipRow

                            anchors.fill: parent
                            anchors.leftMargin: Tokens.padding.medium
                            anchors.rightMargin: Tokens.padding.small
                            spacing: Tokens.spacing.extraSmall

                            StyledText {
                                Layout.fillWidth: true
                                text: appRow.target?.description || appRow.target?.name || Tr.tr("Default")
                                font: Tokens.font.label.medium
                                elide: Text.ElideRight
                            }

                            MaterialIcon {
                                text: "arrow_drop_down"
                                fontStyle: Tokens.font.icon.small
                            }
                        }

                        Menu {
                            id: outputMenu

                            attachTo: outputChip
                            items: sinkItems.instances
                            active: sinkItems.instances.find(i => i.value === appRow.target) ?? null
                            marginY: Tokens.spacing.small
                            onItemSelected: item => Audio.moveStream(appRow.modelData, item.value)
                        }
                    }
                }

                VolumeSlider {
                    Layout.fillWidth: true
                    node: appRow.modelData
                }
            }
        }

        IconTextButton {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium
            inactiveColour: Colours.palette.m3primaryContainer
            inactiveOnColour: Colours.palette.m3onPrimaryContainer
            verticalPadding: Tokens.padding.extraSmall
            text: Tr.tr("Open settings")
            icon: "settings"

            onClicked: root.popouts.detachRequested("audio")
        }
    }

    component VolumeSlider: RowLayout {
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
}
