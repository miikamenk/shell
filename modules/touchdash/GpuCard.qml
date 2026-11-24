pragma ComponentBehavior: Bound

import "../dashboard/performance"
import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services

HeroCard {
    visible: Gpu.type !== GpuType.None
    icon: "desktop_windows"
    label: Tr.tr("GPU")
    subLabel: Gpu.name || (Gpu.detecting ? Tr.tr("Detecting GPU...") : Tr.trCtx("None", "GPU name"))
    usage: Gpu.percentage
    temperature: Gpu.temperature
    accent: Colours.palette.m3secondary

    ServiceRef {
        service: Gpu
    }
}
