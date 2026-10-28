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

    property bool confirmWipe

    signal activated(entry: var, paste: bool)

    function activateCurrent(paste: bool): void {
        const item = list.currentItem as ClipboardItem;
        if (item)
            activated(item.modelData, paste);
    }

    function moveUp(): void {
        list.decrementCurrentIndex();
    }

    function moveDown(): void {
        list.incrementCurrentIndex();
    }

    function removeCurrent(): void {
        const item = list.currentItem as ClipboardItem;
        if (item)
            Clipboard.remove(item.modelData);
    }

    function pinCurrent(): void {
        const item = list.currentItem as ClipboardItem;
        if (item)
            Clipboard.togglePin(item.modelData);
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.medium
            spacing: Tokens.spacing.small

            StyledText {
                Layout.fillWidth: true
                text: Tr.trN("%n item", "%n items", Clipboard.entries.length)
                color: Colours.palette.m3onSurfaceVariant
                font: Tokens.font.label.large
            }

            StyledText {
                visible: root.confirmWipe
                text: Tr.tr("Clear all history?")
                color: Colours.palette.m3error
                font: Tokens.font.label.large
            }

            TextButton {
                visible: Clipboard.entries.length > 0
                isRound: true
                type: root.confirmWipe ? TextButton.Filled : TextButton.Text
                text: root.confirmWipe ? Tr.trCtx("Clear", "button") : Tr.trCtx("Clear all", "button")
                onClicked: {
                    if (root.confirmWipe) {
                        Clipboard.wipe();
                        root.confirmWipe = false;
                    } else {
                        root.confirmWipe = true;
                    }
                }
            }
        }

        StyledListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true
            spacing: Tokens.spacing.small
            reuseItems: true
            cacheBuffer: Tokens.sizes.launcher.itemHeight * 4

            model: ScriptModel {
                values: Clipboard.query(root.search)
                onValuesChanged: list.currentIndex = 0
            }

            highlightFollowsCurrentItem: false
            highlight: StyledRect {
                radius: Tokens.rounding.large
                color: Colours.palette.m3onSurface
                opacity: 0.08

                y: list.currentItem?.y ?? 0
                implicitWidth: list.width
                implicitHeight: list.currentItem?.implicitHeight ?? 0

                Behavior on y {
                    Anim {}
                }

                Behavior on implicitHeight {
                    Anim {}
                }
            }

            delegate: ClipboardItem {
                onActivated: paste => root.activated(modelData, paste)
            }

            StyledScrollBar.vertical: StyledScrollBar {
                flickable: list
            }

            Loader {
                anchors.centerIn: parent
                active: list.count === 0

                sourceComponent: ColumnLayout {
                    spacing: Tokens.spacing.small

                    MaterialIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.search ? "search_off" : "content_paste_off"
                        color: Colours.palette.m3outline
                        fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.search ? Tr.tr("No matches") : Tr.tr("Clipboard history is empty")
                        color: Colours.palette.m3outline
                        font: Tokens.font.body.large
                    }
                }
            }
        }
    }

    Timer {
        running: root.confirmWipe
        interval: 4000
        onTriggered: root.confirmWipe = false
    }
}
