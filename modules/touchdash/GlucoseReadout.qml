import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Latest reading in one row: trend arrow, value, 5-minute change and age.
// Shared by the top dashboard and the lock screen.
RowLayout {
    id: root

    property font valueFont: Tokens.font.title.large
    property bool showAge: true

    readonly property color accent: {
        if (Glucose.stale)
            return Colours.palette.m3onSurfaceVariant;
        switch (Glucose.level) {
        case "urgentLow":
        case "low":
            return Colours.palette.m3error;
        case "urgentHigh":
        case "high":
            return Colours.palette.m3tertiary;
        default:
            return Colours.palette.m3primary;
        }
    }

    spacing: Tokens.spacing.small

    MaterialIcon {
        visible: Glucose.hasReading && !Glucose.stale
        text: Glucose.trendIcon
        color: root.accent
        fontStyle: Tokens.font.icon.large
    }

    StyledText {
        text: Glucose.valueText
        color: root.accent
        font: root.valueFont
        opacity: Glucose.stale ? 0.5 : 1
    }

    StyledText {
        visible: !Glucose.stale && text !== ""
        text: Glucose.deltaText
        color: root.accent
        opacity: 0.8
        font: Tokens.font.body.medium
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.showAge
        text: Glucose.error && !Glucose.hasReading ? qsTr("Nightscout unreachable") : !Glucose.hasReading ? qsTr("No readings yet") : Glucose.minutesAgo === 0 ? qsTr("%1 · now").arg(Glucose.unitText) : qsTr("%1 · %2 min ago").arg(Glucose.unitText).arg(Glucose.minutesAgo)
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.small
        elide: Text.ElideRight
    }
}
