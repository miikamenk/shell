import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Remaining time of the soonest running timer; takes no space while nothing runs
StyledRect {
    id: root

    required property ScreenState screenState

    readonly property var soonest: Timers.soonest

    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: soonest ? layout.implicitHeight + Tokens.padding.small * 2 : 0
    opacity: soonest ? 1 : 0
    clip: true

    radius: Tokens.rounding.full
    color: Colours.palette.m3primaryContainer

    Behavior on implicitHeight {
        Anim {
            type: Anim.SlowEffects
        }
    }

    Behavior on opacity {
        Anim {
            type: Anim.DefaultEffects
        }
    }

    StateLayer {
        radius: root.radius
        color: Colours.palette.m3onPrimaryContainer
        onClicked: {
            // The Planner tab's index depends on which tabs before it are enabled
            const conf = root.Config.dashboard;
            root.screenState.dashboardTab = [conf.showDashboard, conf.showMedia, conf.showPerformance, conf.showWeather].filter(Boolean).length;
            root.screenState.dashboard = true;
        }
    }

    ColumnLayout {
        id: layout

        anchors.centerIn: parent
        spacing: 0

        MaterialIcon {
            Layout.alignment: Qt.AlignHCenter
            text: root.soonest?.icon ?? "timer"
            color: Colours.palette.m3onPrimaryContainer
            fontStyle: Tokens.font.icon.small
        }

        // Stacked digits so it fits the narrow bar
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            text: root.soonest ? Timers.format(root.soonest.left, false).split(":").join("\n") : ""
            color: Colours.palette.m3onPrimaryContainer
            font: Tokens.font.mono.small
            lineHeight: 0.9
        }
    }
}
