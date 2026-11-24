pragma ComponentBehavior: Bound

import "../dashboard/performance"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

// Touch dashboard built from the dashboard's own cards.
// Landscape strip (e.g. 1920x480): one row of cards. Portrait: a scrollable column.
StyledRect {
    id: root

    signal hideRequested

    readonly property bool landscape: width > height * 1.5

    color: Colours.palette.m3surface

    Loader {
        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        sourceComponent: root.landscape ? landscapeLayout : portraitLayout
    }

    Component {
        id: landscapeLayout

        RowLayout {
            spacing: Tokens.spacing.medium

            Clock {
                Layout.fillHeight: true
                Layout.preferredWidth: 230
                Layout.maximumWidth: 230
                visible: TouchDashConfig.showClock
                vertical: true
                onHideRequested: root.hideRequested()
            }

            // Keeps a hide button reachable when the clock card is turned off
            StyledRect {
                Layout.fillHeight: true
                Layout.preferredWidth: hideBtn.implicitWidth + Tokens.padding.large * 2
                visible: !TouchDashConfig.showClock
                color: Colours.tPalette.m3surfaceContainer
                radius: Tokens.rounding.extraLarge * 1.5

                TouchButton {
                    id: hideBtn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Tokens.padding.large
                    type: IconButton.Tonal
                    icon: "visibility_off"
                    onClicked: root.hideRequested()
                }
            }

            TouchMedia {
                Layout.fillWidth: true
                Layout.fillHeight: true
                horizontal: true
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: false
                Layout.preferredWidth: 360
                Layout.maximumWidth: 360
                visible: TouchDashConfig.showSystem
                spacing: Tokens.spacing.medium

                CpuCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                GpuCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: false
                Layout.preferredWidth: 300
                Layout.maximumWidth: 300
                visible: TouchDashConfig.showMemory
                spacing: Tokens.spacing.medium

                MemoryCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                StorageCard {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }
        }
    }

    Component {
        id: portraitLayout

        Flickable {
            id: flick

            contentHeight: col.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            ColumnLayout {
                id: col

                width: flick.width
                spacing: Tokens.spacing.medium

                Clock {
                    Layout.fillWidth: true
                    onHideRequested: root.hideRequested()
                }

                TouchMedia {
                    Layout.fillWidth: true
                }

                CpuCard {
                    Layout.fillWidth: true
                    visible: TouchDashConfig.showSystem
                }

                GpuCard {
                    Layout.fillWidth: true
                    visible: TouchDashConfig.showSystem && Gpu.type !== GpuType.None
                }

                GridLayout {
                    Layout.fillWidth: true
                    visible: TouchDashConfig.showMemory
                    columns: 2
                    rowSpacing: Tokens.spacing.medium
                    columnSpacing: Tokens.spacing.medium

                    MemoryCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }

                    StorageCard {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }

                    NetworkCard {
                        Layout.columnSpan: 2
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
