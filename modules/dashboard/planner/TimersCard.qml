pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services

ColumnLayout {
    id: root

    function addFromField(): void {
        // "10m tea" adds a 10 minute timer named tea
        const text = field.text.trim();
        const space = text.indexOf(" ");
        const duration = Timers.parseDuration(space < 0 ? text : text.slice(0, space));
        if (duration > 0) {
            Timers.addTimer(duration, space < 0 ? "" : text.slice(space + 1).trim());
            field.text = "";
        }
    }

    anchors.fill: parent
    spacing: Tokens.spacing.medium

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "timer"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Timers")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }
    }

    StyledTextField {
        id: field

        Layout.fillWidth: true
        verticalPadding: Tokens.padding.small
        placeholderText: Tr.tr("Duration and name, like \"10m tea\"")
        leadingIcon: "add_alarm"
        onAccepted: root.addFromField()
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        Repeater {
            model: [1, 5, 10, 25]

            TextButton {
                required property int modelData

                Layout.fillWidth: true
                isRound: true
                type: TextButton.Tonal
                text: Tr.tr("%1m").arg(modelData)
                onClicked: Timers.addTimer(modelData * 60000, "")
            }
        }
    }

    StyledListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true

        clip: true
        spacing: Tokens.spacing.small
        model: Timers.timers

        delegate: TimerRow {}

        StyledText {
            anchors.centerIn: parent
            visible: list.count === 0
            text: Tr.tr("No timers")
            color: Colours.palette.m3outline
        }
    }
}
