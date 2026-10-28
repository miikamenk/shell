import "planner"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

RowLayout {
    id: root

    spacing: Tokens.spacing.medium

    Card {
        Layout.preferredWidth: Tokens.sizes.dashboard.userWidth
        Layout.fillHeight: true

        TimersCard {}
    }

    Card {
        Layout.preferredWidth: Math.round(Tokens.sizes.dashboard.userWidth * 0.85)
        Layout.fillHeight: true

        FocusCard {}
    }

    ColumnLayout {
        Layout.preferredWidth: Tokens.sizes.dashboard.userWidth
        Layout.fillHeight: true
        spacing: Tokens.spacing.medium

        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            implicitHeight: 220

            TodoCard {}
        }

        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 150
            implicitHeight: 150

            NotesCard {}
        }
    }
}
