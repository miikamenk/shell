pragma Singleton

import QtQuick
import Quickshell
import Caelestia
import Caelestia.Config
import Caelestia.Services
import qs.utils

// Calendar events from the ICS feeds in services.calendar, parsed by CalendarEvents
Singleton {
    id: root

    readonly property bool enabled: sources.length > 0
    readonly property list<var> sources: GlobalConfig.services.calendar.sources.values.map(s => ({
                name: s.name,
                url: s.url,
                colour: s.colour
            })).filter(s => s.url)
    readonly property int revision: CalendarEvents.revision
    readonly property bool loading: CalendarEvents.loading

    function eventsForDay(day: date): list<var> {
        CUtils.dependency(revision);
        return CalendarEvents.eventsForDay(day);
    }

    function coloursForMonth(year: int, month: int): var {
        CUtils.dependency(revision);
        // CalendarEvents takes 1-based months
        return CalendarEvents.coloursForMonth(year, month + 1);
    }

    function upcoming(limit: int): list<var> {
        CUtils.dependency(revision);
        return CalendarEvents.upcoming(limit);
    }

    function refresh(): void {
        CalendarEvents.refresh();
    }

    Binding {
        target: CalendarEvents
        property: "cacheDir"
        value: `${Paths.cache}/calendar`
    }

    Binding {
        target: CalendarEvents
        property: "refreshInterval"
        value: GlobalConfig.services.calendar.refreshInterval
    }

    // Set last so the cache dir is in place before the first fetch
    Binding {
        target: CalendarEvents
        property: "sources"
        value: root.sources
    }
}
