#pragma once

#include <qstring.h>
#include <qvariantlist.h>

#include "settings/objectnode.hpp"
#include "common.hpp"
#include "enums.hpp"

namespace caelestia::shell::config {

using Qt::StringLiterals::operator""_s;
using settings::vmap;

class PlayerAlias : public settings::ObjectNode {
    CONFIG_NODE(PlayerAlias, settings::ObjectNode)

    CONFIG_PROPERTY(QString, from, {})
    CONFIG_PROPERTY(QString, to, {})
};
CONFIG_LIST_TYPE(PlayerAlias, PlayerAliasList)

class ServiceNightLight : public settings::ObjectNode {
    CONFIG_NODE(ServiceNightLight, settings::ObjectNode)

    CONFIG_PROPERTY(int, temperature, 4000)
    // manual | fixed | sun
    CONFIG_PROPERTY(QString, schedule, u"manual"_s)
    CONFIG_PROPERTY(QString, startTime, u"20:00"_s)
    CONFIG_PROPERTY(QString, endTime, u"07:00"_s)
};

class ServicePomodoro : public settings::ObjectNode {
    CONFIG_NODE(ServicePomodoro, settings::ObjectNode)

    // Minutes
    CONFIG_PROPERTY(int, work, 25)
    CONFIG_PROPERTY(int, shortBreak, 5)
    CONFIG_PROPERTY(int, longBreak, 15)
    CONFIG_PROPERTY(int, cyclesBeforeLongBreak, 4)
    // Start the next phase straight away instead of waiting for a click
    CONFIG_PROPERTY(bool, autoAdvance, true)
};

class ServiceCalendarSource : public settings::ObjectNode {
    CONFIG_NODE(ServiceCalendarSource, settings::ObjectNode)

    CONFIG_PROPERTY(QString, name, {})
    // ICS feed, e.g. Google Calendar's "secret address in iCal format"
    CONFIG_PROPERTY(QString, url, {})
    CONFIG_PROPERTY(QString, colour, {})
};
CONFIG_LIST_TYPE(ServiceCalendarSource, ServiceCalendarSourceList)

class ServiceCalendar : public settings::ObjectNode {
    CONFIG_NODE(ServiceCalendar, settings::ObjectNode)

    CONFIG_LIST(ServiceCalendarSourceList, sources, {})
    // Minutes between refetches
    CONFIG_PROPERTY(int, refreshInterval, 30)
};

class ServiceConfig : public settings::ObjectNode {
    CONFIG_NODE(ServiceConfig, settings::ObjectNode)

    CONFIG_GLOBAL_PROPERTY(QString, weatherLocation, {})
    // Auto guesses based on locale
    CONFIG_GLOBAL_ENUM_PROPERTY(TemperatureUnit, weatherUnits, TemperatureUnit::Auto)
    // Always Celsius by default cause apparently even imperial system users don't use Fahrenheit for perf temps?
    CONFIG_GLOBAL_ENUM_PROPERTY(TemperatureUnit, sensorUnits, TemperatureUnit::Celsius)
    // Binary (KiB/MiB/GiB) or decimal (KB/MB/GB) data sizes
    CONFIG_GLOBAL_ENUM_PROPERTY(DataUnit, dataUnits, DataUnit::Binary)
    CONFIG_GLOBAL_ENUM_PROPERTY(ClockFormat, clockFormat, ClockFormat::Auto)
    CONFIG_GLOBAL_ENUM_PROPERTY(GpuType, gpuType, GpuType::Auto)
    CONFIG_GLOBAL_PROPERTY(int, visualiserBars, 60)
    CONFIG_GLOBAL_PROPERTY(qreal, audioIncrement, 0.1)
    CONFIG_GLOBAL_PROPERTY(qreal, brightnessIncrement, 0.1)
    CONFIG_GLOBAL_PROPERTY(qreal, maxVolume, 1.0)
    CONFIG_GLOBAL_PROPERTY(bool, smartScheme, true)
    CONFIG_GLOBAL_PROPERTY(QString, defaultPlayer, u"Spotify"_s)
    CONFIG_GLOBAL_LIST(PlayerAliasList, playerAliases,
        DEFAULT_ARG({
            vmap({ { u"from"_s, u"com.github.th_ch.youtube_music"_s }, { u"to"_s, u"YT Music"_s } }),
        }))
    CONFIG_GLOBAL_ENUM_PROPERTY(LyricsBackend, lyricsBackend, LyricsBackend::Auto)
    CONFIG_GLOBAL_SUBOBJECT(ServiceNightLight, nightLight)
    CONFIG_GLOBAL_SUBOBJECT(ServicePomodoro, pomodoro)
    CONFIG_GLOBAL_PROPERTY(bool, timerSound, true)
    CONFIG_GLOBAL_SUBOBJECT(ServiceCalendar, calendar)
};

} // namespace caelestia::shell::config
