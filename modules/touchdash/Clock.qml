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

StyledRect {
    id: clock

    property bool vertical
    // Brightness.Monitor for the screen the dashboard is on
    property var monitor
    readonly property bool brightnessSupported: !!monitor && (monitor.isDdc || monitor.isAppleDisplay)

    signal hideRequested

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.extraLarge * 1.5
    implicitHeight: clockLayout.implicitHeight + Tokens.padding.extraLarge * 2

    GridLayout {
        id: clockLayout

        anchors.fill: parent
        anchors.margins: Tokens.padding.extraLarge
        columns: clock.vertical ? 1 : 2
        rowSpacing: Tokens.spacing.large

        // Screen brightness, only for displays that can change it (DDC/CI or Apple)
        RowLayout {
            Layout.columnSpan: clockLayout.columns
            Layout.fillWidth: true
            visible: clock.brightnessSupported
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: `brightness_${Math.round(brightnessSlider.value * 6) + 1}`
                color: Colours.palette.m3secondary
                fontStyle: Tokens.font.icon.large
            }

            StyledSlider {
                id: brightnessSlider

                Layout.fillWidth: true
                Layout.preferredHeight: 28
                value: clock.monitor?.brightness ?? 0
                onMoved: clock.monitor?.setBrightness(value)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: clock.vertical
            spacing: 0

            Item {
                Layout.fillHeight: true
                visible: clock.vertical
            }

            // Shrinks to fit so it never spills out of a narrow card
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 24
                text: `${Time.hourStr}:${Time.minuteStr}`
                color: Colours.palette.m3primary
                font: Tokens.font.clock.size(56).weight(Font.DemiBold).build()
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Time.format("dddd")
                color: Colours.palette.m3secondary
                font: Tokens.font.title.large
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: Time.format("d MMMM")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.title.medium
                elide: Text.ElideRight
            }

            // Small weather indicator
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Tokens.spacing.medium
                spacing: Tokens.spacing.small

                Component.onCompleted: Weather.reload()

                MaterialIcon {
                    animate: true
                    text: Weather.icon
                    color: Colours.palette.m3secondary
                    fontStyle: Tokens.font.icon.large
                }

                StyledText {
                    animate: true
                    text: Weather.temp
                    color: Colours.palette.m3onSurface
                    font: Tokens.font.title.medium
                }
            }

            // Blood sugar from Nightscout: value, trend and change since the last reading
            StyledRect {
                id: glucose

                readonly property color accent: {
                    if (Glucose.stale)
                        return Colours.palette.m3onSurfaceVariant;
                    switch (Glucose.level) {
                    case "urgentLow":
                    case "urgentHigh":
                        return Colours.palette.m3onError;
                    case "low":
                        return Colours.palette.m3error;
                    case "high":
                        return Colours.palette.m3tertiary;
                    default:
                        return Colours.palette.m3primary;
                    }
                }

                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Tokens.spacing.medium
                visible: Glucose.configured
                implicitWidth: glucoseLayout.implicitWidth + Tokens.padding.large * 2
                implicitHeight: glucoseLayout.implicitHeight + Tokens.padding.small * 2
                radius: Tokens.rounding.full
                color: !Glucose.stale && Glucose.level.startsWith("urgent") ? Colours.palette.m3error : Colours.tPalette.m3surfaceContainerHigh

                ColumnLayout {
                    id: glucoseLayout

                    anchors.centerIn: parent
                    spacing: 0

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Tokens.spacing.small

                        MaterialIcon {
                            visible: Glucose.hasReading && !Glucose.stale
                            text: Glucose.trendIcon
                            color: glucose.accent
                            fontStyle: Tokens.font.icon.large
                        }

                        StyledText {
                            text: Glucose.valueText
                            color: glucose.accent
                            font: Tokens.font.title.large
                            // An old reading is faded so it isn't mistaken for a current one
                            opacity: Glucose.stale ? 0.5 : 1
                        }

                        StyledText {
                            visible: !Glucose.stale && text !== ""
                            text: Glucose.deltaText
                            color: glucose.accent
                            opacity: 0.8
                            font: Tokens.font.body.medium
                        }
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Glucose.error && !Glucose.hasReading ? qsTr("Nightscout unreachable") : !Glucose.hasReading ? qsTr("No readings yet") : Glucose.minutesAgo === 0 ? qsTr("%1 · now").arg(Glucose.unitText) : qsTr("%1 · %2 min ago").arg(Glucose.unitText).arg(Glucose.minutesAgo)
                        color: !Glucose.stale && Glucose.level.startsWith("urgent") ? Colours.palette.m3onError : Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.small
                    }
                }
            }

            Item {
                Layout.fillHeight: true
                visible: clock.vertical
            }
        }

        TouchButton {
            Layout.alignment: clock.vertical ? Qt.AlignHCenter | Qt.AlignBottom : Qt.AlignRight | Qt.AlignVCenter
            type: IconButton.Tonal
            icon: "visibility_off"
            onClicked: clock.hideRequested()
        }
    }
}
