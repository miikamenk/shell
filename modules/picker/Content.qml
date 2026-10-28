pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property ScreenState screenState
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property list<var> tabs: [
        {
            icon: "content_paste",
            text: Tr.tr("Clipboard"),
            placeholder: Tr.tr("Search clipboard history")
        },
        {
            icon: "mood",
            text: Tr.tr("Emoji"),
            placeholder: Tr.tr("Search emoji, symbols and kaomoji")
        }
    ]
    readonly property var currentView: views.currentIndex === 0 ? clipboardList : emojiGrid

    function close(): void {
        screenState.picker = false;
    }

    function setTab(index: int): void {
        screenState.pickerTab = (index + tabs.length) % tabs.length;
        search.text = "";
    }

    implicitWidth: Tokens.sizes.launcher.itemWidth + padding * 2
    implicitHeight: Math.min(maxHeight, layout.implicitHeight + padding * 2 - Math.max(0, padding - Config.border.thickness))

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)
        spacing: root.padding

        RowLayout {
            Layout.fillWidth: true
            visible: root.tabs.length > 1
            spacing: Tokens.spacing.small

            Repeater {
                model: root.tabs

                IconTextButton {
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    isRound: true
                    type: IconTextButton.Tonal
                    icon: modelData.icon
                    checked: root.screenState.pickerTab === index
                    isToggle: true
                    text: modelData.text
                    onClicked: root.setTab(index)
                }
            }
        }

        StackLayout {
            id: views

            Layout.fillWidth: true
            Layout.preferredHeight: (Tokens.sizes.launcher.itemHeight + Tokens.spacing.small) * Config.picker.maxShown
            currentIndex: Math.min(root.screenState.pickerTab, root.tabs.length - 1)

            ClipboardList {
                id: clipboardList

                search: search.text
                onActivated: (entry, paste) => {
                    Clipboard.copy(entry, paste);
                    if (paste || GlobalConfig.picker.closeOnCopy)
                        root.close();
                }
            }

            EmojiGrid {
                id: emojiGrid

                search: search.text
                onActivated: (text, paste) => {
                    Emojis.use(text, paste);
                    if (paste || GlobalConfig.picker.closeOnCopy)
                        root.close();
                }
            }
        }

        SearchBar {
            id: search

            Layout.fillWidth: true

            topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
            bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

            placeholderText: root.tabs[views.currentIndex]?.placeholder ?? ""

            onAccepted: root.currentView?.activateCurrent(false)

            Keys.onUpPressed: root.currentView?.moveUp()
            Keys.onDownPressed: root.currentView?.moveDown()
            Keys.onEscapePressed: root.close()

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && (event.modifiers & Qt.ShiftModifier)) {
                    root.currentView?.activateCurrent(true);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Tab && ctrl) {
                    root.setTab(root.screenState.pickerTab + 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backtab && ctrl) {
                    root.setTab(root.screenState.pickerTab - 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Tab && root.currentView === emojiGrid) {
                    emojiGrid.moveNext();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backtab && root.currentView === emojiGrid) {
                    emojiGrid.movePrev();
                    event.accepted = true;
                } else if (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N)) {
                    root.currentView?.moveDown();
                    event.accepted = true;
                } else if (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
                    root.currentView?.moveUp();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Delete && root.currentView === clipboardList) {
                    clipboardList.removeCurrent();
                    event.accepted = true;
                } else if (ctrl && event.key === Qt.Key_S && root.currentView === clipboardList) {
                    clipboardList.pinCurrent();
                    event.accepted = true;
                }
            }

            Component.onCompleted: forceActiveFocus()

            Connections {
                function onPickerChanged(): void {
                    if (!root.screenState.picker)
                        search.text = "";
                    else
                        search.forceActiveFocus();
                }

                target: root.screenState
            }
        }
    }
}
