import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.services

ColumnLayout {
    id: root

    anchors.fill: parent
    spacing: Tokens.spacing.small

    RowLayout {
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "sticky_note_2"
            color: Colours.palette.m3primary
        }

        StyledText {
            Layout.fillWidth: true
            text: Tr.tr("Notes")
            font: Tokens.font.body.builders.medium.weight(Font.Medium).build()
        }
    }

    StyledFlickable {
        id: flick

        Layout.fillWidth: true
        Layout.fillHeight: true

        clip: true
        contentHeight: area.implicitHeight
        flickableDirection: Flickable.VerticalFlick

        TextArea.flickable: TextArea {
            id: area

            text: Notebook.notes
            placeholderText: Tr.tr("Jot something down")
            placeholderTextColor: Colours.palette.m3outline
            color: Colours.palette.m3onSurface
            selectionColor: Colours.palette.m3primary
            selectedTextColor: Colours.palette.m3onPrimary
            font.family: Tokens.font.body.small.family
            font.pointSize: Tokens.font.body.small.pointSize
            wrapMode: TextArea.Wrap
            background: null
            padding: 0

            onTextChanged: {
                if (text !== Notebook.notes)
                    Notebook.setNotes(text);
            }
        }
    }
}
