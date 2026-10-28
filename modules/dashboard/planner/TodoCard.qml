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

    anchors.fill: parent
    spacing: Tokens.spacing.small

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "checklist"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: Notebook.todos.length > 0 ? Tr.trN("%n left", "%n left", Notebook.remaining) : Tr.tr("Todo")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }

        TextButton {
            visible: Notebook.todos.some(t => t.done)
            isRound: true
            type: TextButton.Text
            text: Tr.trCtx("Clear done", "button")
            onClicked: Notebook.clearDone()
        }
    }

    StyledTextField {
        id: field

        Layout.fillWidth: true
        verticalPadding: Tokens.padding.small
        placeholderText: Tr.tr("Add a task")
        leadingIcon: "add_task"
        onAccepted: {
            Notebook.addTodo(text);
            text = "";
        }
    }

    StyledListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true

        clip: true
        spacing: Tokens.spacing.extraSmall
        model: Notebook.todos

        delegate: TodoRow {
            list: list
        }

        StyledText {
            anchors.centerIn: parent
            visible: list.count === 0
            text: Tr.tr("Nothing to do")
            color: Colours.palette.m3outline
        }
    }
}
