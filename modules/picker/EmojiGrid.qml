pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.containers
import qs.components.controls
import qs.services

Item {
    id: root

    required property string search

    readonly property list<string> groupIcons: ["mood", "emoji_people", "emoji_nature", "emoji_food_beverage", "emoji_transportation", "emoji_events", "emoji_objects", "emoji_symbols", "emoji_flags"]
    readonly property list<var> categories: [
        {
            id: "recent",
            icon: "history",
            name: Tr.tr("Recently used")
        },
        ...Emojis.groups.map((name, i) => ({
                    id: i,
                    icon: groupIcons[i] ?? "category",
                    name
                })),
        {
            id: "symbols",
            icon: "special_character",
            name: Tr.tr("Symbols")
        },
        {
            id: "kaomoji",
            icon: "sentiment_very_satisfied",
            name: Tr.tr("Kaomoji")
        }
    ]
    property var category: Emojis.recent.length > 0 ? "recent" : 0

    readonly property bool wide: category === "kaomoji"
    readonly property int columns: wide ? 3 : 10
    readonly property var currentEntry: (grid.currentItem as Cell)?.modelData ?? null

    signal activated(text: string, paste: bool)

    function activateCurrent(paste: bool): void {
        if (currentEntry)
            activated(Emojis.withTone(currentEntry), paste);
    }

    function moveUp(): void {
        grid.moveCurrentIndexUp();
    }

    function moveDown(): void {
        grid.moveCurrentIndexDown();
    }

    function moveNext(): void {
        grid.moveCurrentIndexRight();
    }

    function movePrev(): void {
        grid.moveCurrentIndexLeft();
    }

    Component.onCompleted: Emojis.load()

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.small

        // Category strip, hidden while searching since results span every category but kaomoji
        RowLayout {
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: root.categories

                IconButton {
                    required property var modelData

                    Layout.fillWidth: true
                    icon: modelData.icon
                    type: IconButton.Text
                    isToggle: true
                    checked: root.category === modelData.id
                    disabled: !!root.search && modelData.id !== "kaomoji"
                    onClicked: root.category = modelData.id
                }
            }
        }

        GridView {
            id: grid

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            reuseItems: true
            keyNavigationWraps: false
            boundsBehavior: Flickable.StopAtBounds

            cellWidth: Math.floor(width / root.columns)
            cellHeight: root.wide ? Tokens.sizes.launcher.itemHeight : cellWidth

            model: ScriptModel {
                values: Emojis.loaded ? Emojis.query(root.search, root.search && root.category !== "kaomoji" ? null : root.category) : []
                onValuesChanged: grid.currentIndex = 0
            }

            highlightFollowsCurrentItem: true
            highlightMoveDuration: 0
            highlight: StyledRect {
                radius: Tokens.rounding.medium
                color: Colours.palette.m3onSurface
                opacity: 0.08
            }

            delegate: Cell {}

            StyledScrollBar.vertical: StyledScrollBar {
                flickable: grid
            }

            Loader {
                anchors.centerIn: parent
                active: grid.count === 0 && Emojis.loaded

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.search ? "search_off" : "history"
                        color: Colours.palette.m3outline
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.search ? Tr.tr("No matches") : Tr.tr("Nothing used yet")
                        color: Colours.palette.m3outline
                        font: Tokens.font.body.large
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.medium
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: root.currentEntry?.name || root.currentEntry?.keywords || (root.categories.find(c => c.id === root.category)?.name ?? "")
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.large
                elide: Text.ElideRight
            }

            StyledText {
                text: Tr.tr("Skin tone")
                color: Colours.palette.m3outline
                font: Tokens.font.label.medium
            }

            Repeater {
                model: ["✋", "✋🏻", "✋🏼", "✋🏽", "✋🏾", "✋🏿"]

                StyledRect {
                    id: toneBtn

                    required property string modelData
                    required property int index

                    implicitWidth: toneText.implicitHeight + Tokens.padding.small
                    implicitHeight: implicitWidth
                    radius: Tokens.rounding.full
                    color: Emojis.skinTone === index - 1 ? Colours.palette.m3secondaryContainer : "transparent"

                    StateLayer {
                        radius: Tokens.rounding.full
                        onClicked: Emojis.setSkinTone(toneBtn.index - 1)
                    }

                    StyledText {
                        id: toneText

                        anchors.centerIn: parent
                        text: toneBtn.modelData
                        font: Tokens.font.body.medium
                    }
                }
            }
        }
    }

    component Cell: Item {
        id: cell

        required property var modelData
        required property int index

        implicitWidth: grid.cellWidth
        implicitHeight: grid.cellHeight

        StateLayer {
            radius: Tokens.rounding.medium
            onClicked: {
                grid.currentIndex = cell.index;
                root.activated(Emojis.withTone(cell.modelData), false);
            }
        }

        StyledText {
            anchors.fill: parent
            anchors.margins: Tokens.padding.small
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: Emojis.withTone(cell.modelData)
            font: root.wide ? Tokens.font.body.small : Tokens.font.body.builders.large.size(Math.round(grid.cellWidth * 0.42)).build()
            fontSizeMode: Text.Fit
            minimumPointSize: 6
            elide: Text.ElideRight
        }
    }
}
