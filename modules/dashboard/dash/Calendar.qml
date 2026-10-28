pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import M3Shapes
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.components.effects
import qs.services

CustomMouseArea {
    id: root

    required property ScreenState screenState

    property date currentDate: screenState.dashboardDate
    readonly property int currMonth: currentDate.getMonth()
    readonly property int currYear: currentDate.getFullYear()
    readonly property int nonAnimCurrMonth: screenState.dashboardDate.getMonth()
    readonly property int nonAnimCurrYear: screenState.dashboardDate.getFullYear()

    // Day whose events are listed below the grid
    property date selectedDate: new Date()
    readonly property var monthColours: Events.enabled ? Events.coloursForMonth(currYear, currMonth) : ({})
    readonly property list<var> selectedEvents: Events.enabled ? Events.eventsForDay(selectedDate) : []
    readonly property bool selectedIsToday: selectedDate.toDateString() === new Date().toDateString()
    readonly property var nextEvent: Events.enabled && selectedIsToday && selectedEvents.length === 0 ? (Events.upcoming(1)[0] ?? null) : null

    readonly property int animDirection: screenState.dashboardDate > currentDate ? -1 : 1
    property real animTranslate
    property real animOpacity: 1

    function onWheel(event: WheelEvent): void {
        if (event.angleDelta.y > 0)
            screenState.dashboardDate = new Date(nonAnimCurrYear, nonAnimCurrMonth - 1, 1);
        else if (event.angleDelta.y < 0)
            screenState.dashboardDate = new Date(nonAnimCurrYear, nonAnimCurrMonth + 1, 1);
    }

    anchors.left: parent.left
    anchors.right: parent.right
    implicitHeight: inner.implicitHeight + inner.anchors.margins * 2

    acceptedButtons: Qt.MiddleButton
    onClicked: root.screenState.dashboardDate = new Date()

    Anim {
        id: trOutAnim

        running: false
        target: root
        property: "animTranslate"
        to: root.Tokens.padding.extraLarge * root.animDirection
        type: Anim.FastSpatial
    }

    Behavior on currentDate {
        SequentialAnimation {
            ParallelAnimation {
                ScriptAction {
                    script: Qt.callLater(() => trOutAnim.start())
                }
                Anim {
                    target: root
                    property: "animOpacity"
                    to: 0
                    type: Anim.FastEffects
                }
            }
            ScriptAction {
                script: {
                    trOutAnim.complete();
                    root.animTranslate = root.Tokens.padding.extraLarge * -root.animDirection;
                }
            }
            PropertyAction {}
            ParallelAnimation {
                Anim {
                    target: root
                    property: "animTranslate"
                    to: 0
                    type: Anim.DefaultSpatial
                }
                Anim {
                    target: root
                    property: "animOpacity"
                    to: 1
                    type: Anim.DefaultEffects
                }
            }
        }
    }

    ColumnLayout {
        id: inner

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            id: monthNavigationRow

            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            IconButton {
                isRound: true
                icon: "chevron_left"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
                padding: Tokens.padding.small
                onClicked: root.screenState.dashboardDate = new Date(root.nonAnimCurrYear, root.nonAnimCurrMonth - 1, 1)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                implicitWidth: monthYearDisplay.implicitWidth + Tokens.padding.large * 2
                implicitHeight: monthYearDisplay.implicitHeight + Tokens.padding.extraSmall * 2

                StateLayer {
                    color: Colours.palette.m3primary
                    radius: pressed ? Tokens.rounding.small : height / 2
                    disabled: {
                        const now = new Date();
                        return root.nonAnimCurrMonth === now.getMonth() && root.nonAnimCurrYear === now.getFullYear();
                    }
                    onClicked: root.screenState.dashboardDate = new Date()

                    Behavior on radius {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                StyledText {
                    id: monthYearDisplay

                    opacity: root.animOpacity
                    transform: Translate {
                        x: root.animTranslate
                    }

                    anchors.centerIn: parent
                    text: grid.title
                    color: Colours.palette.m3primary
                    font: Tokens.font.title.builders.small.capitalisation(Font.Capitalize).build()
                }
            }

            IconButton {
                isRound: true
                icon: "chevron_right"
                type: IconButton.Text
                font: Tokens.font.icon.builders.small.weight(Font.Bold).build()
                padding: Tokens.padding.small
                onClicked: root.screenState.dashboardDate = new Date(root.nonAnimCurrYear, root.nonAnimCurrMonth + 1, 1)
            }
        }

        DayOfWeekRow {
            id: daysRow

            Layout.fillWidth: true
            locale: grid.locale

            delegate: StyledText {
                required property var model

                horizontalAlignment: Text.AlignHCenter
                text: model.shortName
                font: Tokens.font.body.builders.small.weight(Font.Medium).build()
                color: (model.day === 0 || model.day === 6) ? Colours.palette.m3tertiary : Colours.palette.m3onSurface
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight

            opacity: root.animOpacity
            transform: Translate {
                x: root.animTranslate
            }

            MonthGrid {
                id: grid

                month: root.currMonth
                year: root.currYear

                anchors.fill: parent

                spacing: 3
                locale: Tr.locale

                delegate: Item {
                    id: dayItem

                    required property var model

                    readonly property bool inMonth: dayItem.model.month === grid.month
                    readonly property list<string> dots: inMonth ? (root.monthColours[dayItem.model.day] ?? []).slice(0, 3) : []
                    readonly property bool selected: dayItem.model.date.toDateString() === root.selectedDate.toDateString()

                    implicitWidth: implicitHeight
                    implicitHeight: text.implicitHeight + Tokens.padding.small

                    TapHandler {
                        onTapped: root.selectedDate = dayItem.model.date
                    }

                    // Selection ring, the today shape covers it when today is selected
                    StyledRect {
                        anchors.centerIn: parent
                        implicitWidth: Math.max(parent.implicitWidth, parent.implicitHeight) + Tokens.padding.extraSmall
                        implicitHeight: implicitWidth
                        radius: Tokens.rounding.full
                        color: "transparent"
                        border.width: dayItem.selected && !dayItem.model.today ? 1.5 : 0
                        border.color: Colours.palette.m3primary
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -1
                        spacing: 2

                        Repeater {
                            model: dayItem.dots

                            StyledRect {
                                required property string modelData

                                implicitWidth: 4
                                implicitHeight: 4
                                radius: 2
                                color: modelData || Colours.palette.m3secondary
                            }
                        }
                    }

                    StyledText {
                        id: text

                        anchors.centerIn: parent

                        horizontalAlignment: Text.AlignHCenter
                        text: grid.locale.toString(dayItem.model.day)
                        color: {
                            const dayOfWeek = dayItem.model.date.getDay();
                            if (dayOfWeek === 0 || dayOfWeek === 6)
                                return Colours.palette.m3tertiary;

                            return Colours.palette.m3onSurfaceVariant;
                        }
                        opacity: dayItem.model.today || dayItem.model.month === grid.month ? 1 : 0.4
                        font: Tokens.font.body.small
                    }
                }
            }

            MaterialShape {
                id: todayIndicator

                readonly property Item todayItem: grid.contentItem.children.find(c => c.model.today) ?? null
                property Item today

                onTodayItemChanged: {
                    if (todayItem)
                        today = todayItem;
                }

                x: today ? today.x + (today.width - implicitWidth) / 2 : 0
                y: today ? today.y - Tokens.padding.extraSmall - 1 : 0

                implicitSize: today ? Math.max(today.implicitWidth, today.implicitHeight) + Tokens.padding.extraSmall * 2 : 0
                shape: MaterialShape.Sunny

                clip: true
                color: Colours.palette.m3primary

                opacity: todayItem ? 1 : 0

                Colouriser {
                    x: -todayIndicator.x
                    y: -todayIndicator.y

                    implicitWidth: grid.width
                    implicitHeight: grid.height

                    source: grid
                    sourceColor: Colours.palette.m3onSurface
                    colorizationColor: Colours.palette.m3onPrimary
                }
            }
        }

        // Events on the selected day
        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.small
            visible: Events.enabled
            spacing: Tokens.spacing.extraSmall

            StyledText {
                text: root.selectedIsToday ? Tr.tr("Today") : Tr.formatDateTime(root.selectedDate, "dddd d MMMM")
                color: Colours.palette.m3primary
                font: Tokens.font.label.large
            }

            Repeater {
                model: root.selectedEvents.slice(0, 3)

                RowLayout {
                    id: eventRow

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    StyledRect {
                        implicitWidth: 3
                        Layout.fillHeight: true
                        radius: 2
                        color: eventRow.modelData.colour.a > 0 ? eventRow.modelData.colour : Colours.palette.m3secondary
                    }

                    StyledText {
                        text: eventRow.modelData.allDay ? Tr.tr("All day") : Tr.formatDateTime(eventRow.modelData.start, Units.twelveHourClock ? "h:mm A" : "hh:mm")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.mono.small
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: eventRow.modelData.title
                        font: Tokens.font.body.small
                        elide: Text.ElideRight
                    }
                }
            }

            StyledText {
                visible: root.selectedEvents.length > 3
                text: Tr.trN("%n more", "%n more", root.selectedEvents.length - 3)
                color: Colours.palette.m3outline
                font: Tokens.font.label.medium
            }

            StyledText {
                Layout.fillWidth: true
                visible: root.selectedEvents.length === 0
                text: root.nextEvent ? Tr.tr("Nothing today · next: %1, %2").arg(root.nextEvent.title).arg(Tr.formatDateTime(root.nextEvent.start, root.nextEvent.allDay ? "ddd d MMM" : (Units.twelveHourClock ? "ddd d MMM h:mm A" : "ddd d MMM hh:mm"))) : Tr.tr("No events")
                color: Colours.palette.m3outline
                font: Tokens.font.body.small
                elide: Text.ElideRight
            }
        }
    }
}
