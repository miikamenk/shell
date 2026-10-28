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

    readonly property string phase: Timers.pomodoroPhase
    readonly property real phaseLength: phase === "idle" ? Timers.phaseLength("work") : Timers.phaseLength(phase)
    readonly property int cycles: Math.max(1, GlobalConfig.services.pomodoro.cyclesBeforeLongBreak)

    anchors.fill: parent
    spacing: Tokens.spacing.medium

    // Pomodoro
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: root.phase === "work" || root.phase === "idle" ? "self_improvement" : "coffee"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: root.phase === "work" ? Tr.tr("Focus") : root.phase === "short" ? Tr.tr("Short break") : root.phase === "long" ? Tr.tr("Long break") : Tr.tr("Pomodoro")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        // Cycle progress towards the long break
        Repeater {
            model: root.cycles

            StyledRect {
                required property int index

                implicitWidth: Tokens.padding.small * 1.5
                implicitHeight: implicitWidth
                radius: Tokens.rounding.full
                color: index < Timers.pomodoroCycle % root.cycles || (root.phase === "long" && Timers.pomodoroCycle > 0) ? Colours.palette.m3primary : Colours.palette.m3outlineVariant
            }
        }
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: ring.implicitHeight

        CircularProgress {
            id: ring

            anchors.horizontalCenter: parent.horizontalCenter
            implicitSize: 150
            strokeWidth: Tokens.padding.small * 1.5
            value: root.phase === "idle" ? 0 : 1 - Timers.pomodoroLeft / Math.max(1, root.phaseLength)
        }

        StyledText {
            anchors.centerIn: ring
            text: Timers.format(root.phase === "idle" ? root.phaseLength : Timers.pomodoroLeft, false)
            font: Tokens.font.mono.builders.medium.scale(1.8).build()
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Tokens.spacing.small

        IconButton {
            icon: Timers.pomodoroRunning ? "pause" : "play_arrow"
            type: IconButton.Filled
            onClicked: Timers.togglePomodoro()
        }

        IconButton {
            visible: root.phase !== "idle"
            icon: "skip_next"
            type: IconButton.Tonal
            onClicked: Timers.skipPhase()
        }

        IconButton {
            visible: root.phase !== "idle"
            icon: "stop"
            type: IconButton.Tonal
            onClicked: Timers.stopPomodoro()
        }
    }

    StyledRect {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Colours.palette.m3outlineVariant
    }

    // Stopwatch
    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "timer_play"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: Timers.format(Timers.stopwatchTime, true)
            font: Tokens.font.mono.builders.medium.scale(1.3).build()
        }

        IconButton {
            icon: Timers.stopwatchRunning ? "pause" : "play_arrow"
            type: IconButton.Tonal
            onClicked: Timers.toggleStopwatch()
        }

        IconButton {
            icon: Timers.stopwatchRunning ? "flag" : "replay"
            type: IconButton.Text
            disabled: !Timers.stopwatchRunning && Timers.stopwatchTime === 0
            onClicked: Timers.stopwatchRunning ? Timers.lap() : Timers.resetStopwatch()
        }
    }

    StyledListView {
        Layout.fillWidth: true
        Layout.fillHeight: true

        clip: true
        model: Timers.laps

        delegate: RowLayout {
            id: lapRow

            required property real modelData
            required property int index

            width: ListView.view.width

            StyledText {
                Layout.fillWidth: true
                text: Tr.tr("Lap %1").arg(Timers.laps.length - lapRow.index)
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.medium
            }

            StyledText {
                text: Timers.format(lapRow.modelData, true)
                font: Tokens.font.mono.small
            }
        }
    }
}
