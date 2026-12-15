pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.touchdash

// Blood sugar from Nightscout: latest reading and a graph with a selectable time window
Item {
    id: root

    property real hours: 6

    implicitHeight: layout.implicitHeight + Tokens.padding.large * 2

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        anchors.leftMargin: Tokens.padding.largeIncreased
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: "water_drop"
                color: Colours.palette.m3secondary
                fontStyle: Tokens.font.icon.large
            }

            GlucoseReadout {
                Layout.fillWidth: true
                valueFont: Tokens.font.title.large
            }

            Repeater {
                model: [3, 6, 12, 24]

                TextButton {
                    required property int modelData

                    isRound: true
                    isToggle: true
                    checked: root.hours === modelData
                    type: TextButton.Tonal
                    text: qsTr("%1 h").arg(modelData)
                    onClicked: root.hours = modelData
                }
            }
        }

        GlucoseGraph {
            Layout.fillWidth: true
            Layout.preferredHeight: 140
            hours: root.hours
            dotSize: root.hours > 12 ? 2 : 3
        }
    }
}
