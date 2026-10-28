pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    // Night light schedules, mapped to GlobalConfig.services.nightLight.schedule
    readonly property list<MenuItem> nightLightItems: [
        MenuItem {
            text: Tr.trCtx("Manual", "night light schedule")
            icon: "touch_app"
        },
        MenuItem {
            text: Tr.trCtx("Fixed times", "night light schedule")
            icon: "schedule"
        },
        MenuItem {
            text: Tr.trCtx("Sunset to sunrise", "night light schedule")
            icon: "wb_twilight"
        }
    ]
    readonly property list<string> nightLightValues: ["manual", "fixed", "sun"]
    readonly property var timePattern: /^([01]?\d|2[0-3]):[0-5]\d$/

    title: Tr.tr("Night light")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("General")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Night light")
            subtext: NightLight.schedule === "manual" ? Tr.tr("Warm the screen colour temperature with hyprsunset") : NightLight.override !== null ? Tr.tr("Overridden until the schedule next changes") : Tr.tr("Following the schedule")
            checked: NightLight.active
            onToggled: NightLight.setActive(checked)
        }

        SectionHeader {
            text: Tr.tr("Colour")
        }

        StepperRow {
            first: true
            last: true
            label: Tr.tr("Temperature")
            subtext: Tr.tr("Colour temperature in kelvin while night light is on")
            value: GlobalConfig.services.nightLight.temperature
            from: 1000
            to: 6500
            stepSize: 100
            onMoved: v => GlobalConfig.services.nightLight.temperature = Math.round(v)
        }

        SectionHeader {
            text: Tr.tr("Schedule")
        }

        SelectRow {
            first: true
            last: GlobalConfig.services.nightLight.schedule === "manual"
            label: Tr.tr("Schedule")
            subtext: GlobalConfig.services.nightLight.schedule === "sun" ? Tr.tr("Uses sunrise and sunset for your weather location") : Tr.tr("When night light turns on by itself")
            menuItems: root.nightLightItems
            active: root.nightLightItems[Math.max(0, root.nightLightValues.indexOf(GlobalConfig.services.nightLight.schedule))]
            onSelected: item => GlobalConfig.services.nightLight.schedule = root.nightLightValues[root.nightLightItems.indexOf(item)]
        }

        TextFieldRow {
            visible: GlobalConfig.services.nightLight.schedule !== "manual"
            label: GlobalConfig.services.nightLight.schedule === "sun" ? Tr.tr("Fallback start") : Tr.tr("Start")
            subtext: Tr.tr("Time to turn on, as HH:MM")
            smallField: true
            value: GlobalConfig.services.nightLight.startTime
            validate: root.timePattern
            onEditingFinished: value => {
                if (root.timePattern.test(value))
                    GlobalConfig.services.nightLight.startTime = value;
            }
        }

        TextFieldRow {
            last: true
            visible: GlobalConfig.services.nightLight.schedule !== "manual"
            label: GlobalConfig.services.nightLight.schedule === "sun" ? Tr.tr("Fallback end") : Tr.tr("End")
            subtext: Tr.tr("Time to turn off, as HH:MM")
            smallField: true
            value: GlobalConfig.services.nightLight.endTime
            validate: root.timePattern
            onEditingFinished: value => {
                if (root.timePattern.test(value))
                    GlobalConfig.services.nightLight.endTime = value;
            }
        }
    }
}
