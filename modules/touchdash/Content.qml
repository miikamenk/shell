pragma ComponentBehavior: Bound

import "../dashboard/dash"
import "../dashboard/performance"
import "../dashboard/planner"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

// Touch dashboard: one scrolling strip of the dashboard's own cards. Each column of cards
// is a stopping point when swiping. Order, size and stacking come from TouchDashConfig.cards
// (Nexus > Panels > Touch dashboard). Landscape scrolls sideways, portrait scrolls down.
StyledRect {
    id: root

    // Brightness.Monitor for the dashboard's screen (null if unknown)
    property var monitor
    required property ShellScreen targetScreen

    signal hideRequested

    readonly property bool landscape: width > height * 1.5

    // Enabled cards grouped into columns; a stacked card shares the previous column
    readonly property var columns: {
        const cols = [];
        for (const c of TouchDashConfig.cards) {
            if (!c.enabled)
                continue;
            if (c.stack && cols.length && cols[cols.length - 1].ids[0] !== "hide")
                cols[cols.length - 1].ids.push(c.id);
            else
                cols.push({
                    size: c.size,
                    ids: [c.id]
                });
        }
        // Keep a hide button reachable when the clock card is off
        if (!TouchDashConfig.cards.some(c => c.enabled && c.id === "clock"))
            cols.unshift({
                size: 104,
                ids: ["hide"]
            });
        return cols;
    }

    // Length of each column along the scroll direction
    function columnLength(col: var): real {
        return landscape ? col.size : Math.max(...col.ids.map(id => TouchDashConfig.cardInfo[id]?.height ?? 220));
    }

    // Start of each column along the scroll direction, from the column sizes
    readonly property list<real> columnStarts: {
        const starts = [];
        let pos = 0;
        for (const col of columns) {
            starts.push(pos);
            pos += columnLength(col) + pager.spacing;
        }
        return starts;
    }

    function columnInView(index: int): bool {
        const col = columns[index];
        if (!col)
            return false;
        const scroll = landscape ? pager.contentX - pager.originX : pager.contentY - pager.originY;
        const view = landscape ? pager.width : pager.height;
        const pos = columnStarts[index] - scroll;
        return pos + columnLength(col) > 1 && pos < view - 1;
    }

    // The planner's text fields need typing; other cards shouldn't steal keyboard focus
    readonly property bool wantsKeyboard: {
        pager.contentX;
        pager.contentY;
        return columns.some((col, i) => col.ids.some(id => id === "timers" || id === "todo" || id === "notes") && columnInView(i));
    }

    // Wallpaper shows through; dimmed a little so the see-through cards stay readable
    color: Qt.alpha(Colours.palette.m3surface, TouchDashConfig.showWallpaper ? TouchDashConfig.wallpaperDim / 100 : 1)

    // Calendar month state
    ScreenState {
        id: screenState

        modelData: root.targetScreen
        reloadableId: "touchdashScreenState"
    }

    ListView {
        id: pager

        function scrollTo(index: int): void {
            const from = landscape ? contentX : contentY;
            positionViewAtIndex(index, ListView.Beginning);
            const to = landscape ? contentX : contentY;
            if (landscape)
                contentX = from;
            else
                contentY = from;
            scrollAnim.property = landscape ? "contentX" : "contentY";
            scrollAnim.to = to;
            scrollAnim.start();
        }

        readonly property bool landscape: root.landscape
        readonly property real pad: Tokens.padding.large

        // Cards draw past the padding while scrolling; stops line up with the padding
        anchors.fill: parent
        anchors.margins: pad
        orientation: landscape ? ListView.Horizontal : ListView.Vertical
        snapMode: ListView.SnapToItem
        boundsBehavior: Flickable.StopAtBounds
        spacing: Tokens.spacing.medium
        cacheBuffer: 10000 // keep every card alive so media and timers don't reload while swiping
        model: root.columns

        NumberAnimation {
            id: scrollAnim

            target: pager
            duration: 300
            easing.type: Easing.OutCubic
        }

        delegate: Item {
            id: column

            required property var modelData
            required property int index

            readonly property list<string> ids: modelData.ids

            width: pager.landscape ? modelData.size : pager.width
            height: pager.landscape ? pager.height : root.columnLength(modelData)

            GridLayout {
                anchors.fill: parent
                // Stacked cards go under each other on a strip, side by side in portrait
                flow: pager.landscape ? GridLayout.TopToBottom : GridLayout.LeftToRight
                rows: pager.landscape ? column.ids.length : 1
                columns: pager.landscape ? 1 : column.ids.length
                rowSpacing: Tokens.spacing.medium
                columnSpacing: Tokens.spacing.medium

                Repeater {
                    model: column.ids

                    Loader {
                        required property string modelData

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 1
                        sourceComponent: {
                            switch (modelData) {
                            case "clock":
                                return clockCard;
                            case "media":
                                return mediaCard;
                            case "cpu":
                                return cpuCard;
                            case "gpu":
                                return gpuCard;
                            case "memory":
                                return memoryCard;
                            case "storage":
                                return storageCard;
                            case "network":
                                return networkCard;
                            case "calendar":
                                return calendarCard;
                            case "timers":
                                return timersCard;
                            case "focus":
                                return focusCard;
                            case "todo":
                                return todoCard;
                            case "notes":
                                return notesCard;
                            case "hide":
                                return hideCard;
                            }
                            return null;
                        }
                    }
                }
            }
        }
    }

    // One dot per stopping point; lit while that column is on screen. Tap to jump there.
    Grid {
        x: root.landscape ? (parent.width - width) / 2 : parent.width - width - 1
        y: root.landscape ? parent.height - height - 1 : (parent.height - height) / 2
        flow: root.landscape ? Grid.LeftToRight : Grid.TopToBottom
        rows: root.landscape ? 1 : -1
        columns: root.landscape ? -1 : 1
        visible: pager.count > 1 && (pager.contentWidth > pager.width + 1 || pager.contentHeight > pager.height + 1)
        spacing: Tokens.spacing.small

        Repeater {
            model: pager.count

            Item {
                id: dot

                required property int index
                readonly property bool lit: {
                    pager.contentX;
                    pager.contentY;
                    return root.columnInView(index);
                }

                implicitWidth: 14
                implicitHeight: 14

                StyledRect {
                    anchors.centerIn: parent
                    implicitWidth: root.landscape && dot.lit ? 12 : 6
                    implicitHeight: !root.landscape && dot.lit ? 12 : 6
                    radius: Tokens.rounding.full
                    color: dot.lit ? Colours.palette.m3primary : Colours.palette.m3outline

                    Behavior on implicitWidth {
                        Anim {}
                    }
                }

                TapHandler {
                    onTapped: pager.scrollTo(dot.index)
                }
            }
        }
    }

    Component {
        id: clockCard

        Clock {
            vertical: root.landscape
            monitor: root.monitor
            onHideRequested: root.hideRequested()
        }
    }

    Component {
        id: hideCard

        StyledRect {
            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.extraLarge * 1.5

            TouchButton {
                anchors.centerIn: parent
                type: IconButton.Tonal
                icon: "visibility_off"
                onClicked: root.hideRequested()
            }
        }
    }

    Component {
        id: mediaCard

        TouchMedia {
            horizontal: root.landscape
        }
    }

    Component {
        id: cpuCard

        CpuCard {}
    }

    Component {
        id: gpuCard

        GpuCard {}
    }

    Component {
        id: memoryCard

        MemoryCard {}
    }

    Component {
        id: storageCard

        StorageCard {}
    }

    Component {
        id: networkCard

        NetworkCard {}
    }

    Component {
        id: calendarCard

        StyledRect {
            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.extraLarge
            clip: true

            Calendar {
                screenState: screenState
            }
        }
    }

    Component {
        id: timersCard

        Card {
            TimersCard {}
        }
    }

    Component {
        id: focusCard

        Card {
            FocusCard {}
        }
    }

    Component {
        id: todoCard

        Card {
            TodoCard {}
        }
    }

    Component {
        id: notesCard

        Card {
            NotesCard {}
        }
    }
}
