import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services
import qs.modules.touchdash

RowLayout {
    id: root

    required property var lock

    spacing: Tokens.spacing.largeIncreased * 2

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.medium

        WeatherInfo {
            Layout.fillWidth: true
            rootHeight: root.height
        }

        Fetch {
            Layout.fillWidth: true
            rootHeight: root.height
        }

        Media {
            Layout.fillWidth: true
            Layout.fillHeight: true
            lock: root.lock
        }
    }

    Center {
        lock: root.lock
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.medium

        Resources {
            Layout.fillWidth: true
        }

        // Latest blood sugar and the last 3 hours, only when Nightscout is set up
        StyledRect {
            Layout.fillWidth: true
            implicitHeight: glucoseLayout.implicitHeight + Tokens.padding.large * 2
            visible: Glucose.configured

            radius: Tokens.rounding.medium
            color: Colours.tPalette.m3surfaceContainer

            ColumnLayout {
                id: glucoseLayout

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                anchors.leftMargin: Tokens.padding.largeIncreased
                anchors.rightMargin: Tokens.padding.largeIncreased
                spacing: Tokens.spacing.small

                GlucoseReadout {
                    Layout.fillWidth: true
                }

                GlucoseGraph {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 64
                    hours: 3
                    showLabels: false
                    dotSize: 3
                }
            }
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.fillHeight: true

            bottomRightRadius: Tokens.rounding.extraLarge
            radius: Tokens.rounding.medium
            color: Colours.tPalette.m3surfaceContainer

            NotifDock {
                lock: root.lock
            }
        }
    }
}
