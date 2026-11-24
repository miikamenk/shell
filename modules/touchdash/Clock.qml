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

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: clock.vertical
            spacing: 0

            StyledText {
                text: `${Time.hourStr}:${Time.minuteStr}`
                color: Colours.palette.m3primary
                font: Tokens.font.clock.size(56).weight(Font.DemiBold).build()
            }

            StyledText {
                Layout.fillWidth: true
                text: Time.format("dddd")
                color: Colours.palette.m3secondary
                font: Tokens.font.title.large
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                text: Time.format("d MMMM")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.title.medium
                elide: Text.ElideRight
            }
        }

        TouchButton {
            Layout.alignment: clock.vertical ? Qt.AlignLeft | Qt.AlignBottom : Qt.AlignRight | Qt.AlignVCenter
            type: IconButton.Tonal
            icon: "visibility_off"
            onClicked: clock.hideRequested()
        }
    }
}
