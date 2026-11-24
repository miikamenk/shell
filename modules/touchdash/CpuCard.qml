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
    icon: "memory"
    label: Tr.tr("CPU")
    subLabel: Cpu.name
    usage: Cpu.percentage
    temperature: Cpu.temperature
    accent: Colours.palette.m3primary

    ServiceRef {
        service: Cpu
    }
}
