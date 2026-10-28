pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n
import Caelestia.State

Singleton {
    id: root

    readonly property string schedule: GlobalConfig.services.nightLight.schedule
    readonly property int temperature: GlobalConfig.services.nightLight.temperature

    // Sun mode turns on at sunset and off at sunrise, falling back to the fixed window without weather data
    readonly property string startTime: schedule === "sun" && Weather.cc ? Weather.cc.sunset.slice(-5) : GlobalConfig.services.nightLight.startTime
    readonly property string endTime: schedule === "sun" && Weather.cc ? Weather.cc.sunrise.slice(-5) : GlobalConfig.services.nightLight.endTime

    readonly property bool scheduled: schedule !== "manual" && inWindow(Time.hours * 60 + Time.minutes, toMinutes(startTime), toMinutes(endTime))

    // A manual toggle in a scheduled mode holds until the schedule next flips
    property var override: null
    readonly property bool active: schedule === "manual" ? PersistentState.nightLight : (override ?? scheduled)

    property bool ready

    function toggle(): void {
        setActive(!active);
    }

    function setActive(on: bool): void {
        if (schedule === "manual")
            PersistentState.nightLight = on;
        else
            override = on === scheduled ? null : on;
    }

    function toMinutes(time: string): int {
        const [h, m] = time.split(":").map(n => parseInt(n, 10));
        return isNaN(h) ? 0 : h * 60 + (isNaN(m) ? 0 : m);
    }

    function inWindow(now: int, start: int, end: int): bool {
        if (start === end)
            return false;
        if (start < end)
            return now >= start && now < end;
        return now >= start || now < end;
    }

    onScheduledChanged: override = null
    onTemperatureChanged: {
        if (proc.running)
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", `${temperature}`]);
    }
    onActiveChanged: {
        if (ready && GlobalConfig.utilities.toasts.nightLightChanged) {
            if (active)
                Toaster.toast(Tr.tr("Night light enabled"), Tr.tr("Colour temperature set to %1K").arg(temperature), "nightlight");
            else
                Toaster.toast(Tr.tr("Night light disabled"), Tr.tr("Colour temperature restored"), "light_mode");
        }
    }

    Component.onCompleted: Qt.callLater(() => ready = true)

    Process {
        id: proc

        running: root.active
        command: ["hyprsunset", "-t", `${root.temperature}`]
    }
}
