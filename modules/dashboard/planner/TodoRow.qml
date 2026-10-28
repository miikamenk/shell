import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property var modelData
    required property int index
    required property ListView list

    property bool editing

    implicitWidth: list.width
    implicitHeight: row.implicitHeight + Tokens.padding.extraSmall * 2

    HoverHandler {
        id: hover
    }

    StyledRect {
        anchors.fill: parent
        radius: Tokens.rounding.medium
        color: Colours.palette.m3onSurface
        opacity: hover.hovered || handle.pressed ? 0.06 : 0
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tokens.spacing.small

        // Drag to reorder
        MaterialIcon {
            text: "drag_indicator"
            color: Colours.palette.m3outline
            opacity: hover.hovered || handle.pressed ? 1 : 0
            fontStyle: Tokens.font.icon.small

            MouseArea {
                id: handle

                anchors.fill: parent
                anchors.margins: -Tokens.padding.small
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                preventStealing: true

                onPositionChanged: mouse => {
                    if (!pressed)
                        return;
                    const p = mapToItem(root.list.contentItem, mouse.x, mouse.y);
                    const target = root.list.indexAt(10, p.y);
                    if (target >= 0 && target !== root.index)
                        Notebook.moveTodo(root.index, target);
                }
            }
        }

        MaterialIcon {
            text: root.modelData.done ? "check_box" : "check_box_outline_blank"
            color: root.modelData.done ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
            fill: root.modelData.done ? 1 : 0

            StateLayer {
                anchors.margins: -Tokens.padding.extraSmall
                radius: Tokens.rounding.full
                onClicked: Notebook.toggleTodo(root.modelData.id)
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: !root.editing
            text: root.modelData.text
            color: root.modelData.done ? Colours.palette.m3outline : Colours.palette.m3onSurface
            font.strikeout: root.modelData.done
            font.pointSize: Tokens.font.body.small.pointSize
            wrapMode: Text.Wrap

            // Double click to edit
            MouseArea {
                anchors.fill: parent
                onDoubleClicked: root.editing = true
            }
        }

        StyledTextField {
            Layout.fillWidth: true
            visible: root.editing
            verticalPadding: Tokens.padding.extraSmall
            text: root.modelData.text
            onVisibleChanged: {
                if (visible)
                    forceActiveFocus();
            }
            onAccepted: {
                Notebook.editTodo(root.modelData.id, text);
                root.editing = false;
            }
            onActiveFocusChanged: {
                if (!activeFocus && root.editing) {
                    Notebook.editTodo(root.modelData.id, text);
                    root.editing = false;
                }
            }
            Keys.onEscapePressed: root.editing = false
        }

        IconButton {
            opacity: hover.hovered ? 1 : 0
            icon: "delete"
            type: IconButton.Text
            padding: Tokens.padding.extraSmall
            onClicked: Notebook.removeTodo(root.modelData.id)
        }
    }
}
