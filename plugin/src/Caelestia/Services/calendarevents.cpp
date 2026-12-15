#include "calendarevents.hpp"

#include <qcryptographichash.h>
#include <qdir.h>
#include <qfile.h>
#include <qfuturewatcher.h>
#include <qloggingcategory.h>
#include <qnetworkreply.h>
#include <qnetworkrequest.h>
#include <qset.h>
#include <qtconcurrentrun.h>

#include <libical/ical.h>

namespace {

Q_LOGGING_CATEGORY(lcCalendar, "caelestia.calendar", QtInfoMsg)

} // namespace

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

namespace {

// How far around today recurring events are expanded
constexpr int k_windowDaysBack = 186;
constexpr int k_windowDaysAhead = 186;
// Guards against pathological rules (FREQ=SECONDLY and friends)
constexpr int k_maxOccurrences = 2000;

QDateTime toDateTime(const icaltimetype& t) {
    if (icaltime_is_date(t))
        return QDate(t.year, t.month, t.day).startOfDay();
    if (!t.zone) // Floating time, which means local time
        return { QDate(t.year, t.month, t.day), QTime(t.hour, t.minute, t.second) };
    // icaltime_as_timet_with_zone doesn't convert from the time's own zone, so convert explicitly
    return QDateTime::fromSecsSinceEpoch(
        icaltime_as_timet(icaltime_convert_to_zone(t, icaltimezone_get_utc_timezone())));
}

QString text(const char* value) {
    return value ? QString::fromUtf8(value).trimmed() : QString();
}

QString occurrenceKey(const QString& uid, qint64 start) {
    return u"%1|%2"_s.arg(uid).arg(start);
}

// Instances moved or edited individually, to skip when expanding their master event
QSet<QString> overriddenInstances(icalcomponent* root) {
    QSet<QString> overridden;
    for (auto* c = icalcomponent_get_first_component(root, ICAL_VEVENT_COMPONENT); c;
        c = icalcomponent_get_next_component(root, ICAL_VEVENT_COMPONENT)) {
        const auto rid = icalcomponent_get_recurrenceid(c);
        if (!icaltime_is_null_time(rid))
            overridden.insert(occurrenceKey(text(icalcomponent_get_uid(c)), toDateTime(rid).toSecsSinceEpoch()));
    }
    return overridden;
}

QSet<qint64> excludedDates(icalcomponent* c) {
    QSet<qint64> exdates;
    for (auto* p = icalcomponent_get_first_property(c, ICAL_EXDATE_PROPERTY); p;
        p = icalcomponent_get_next_property(c, ICAL_EXDATE_PROPERTY))
        exdates.insert(toDateTime(icalproperty_get_datetime_with_component(p, c)).toSecsSinceEpoch());
    return exdates;
}

CalendarEvent baseEvent(icalcomponent* c, const QString& source, const QColor& colour) {
    const auto dtstart = icalcomponent_get_dtstart(c);
    const auto dtend = icalcomponent_get_dtend(c);

    CalendarEvent event;
    event.title = text(icalcomponent_get_summary(c));
    event.location = text(icalcomponent_get_location(c));
    event.source = source;
    event.colour = colour;
    event.allDay = icaltime_is_date(dtstart);
    event.start = toDateTime(dtstart);
    if (!icaltime_is_null_time(dtend))
        event.end = toDateTime(dtend);
    else
        event.end = event.allDay ? event.start.addDays(1) : event.start;
    return event;
}

struct Window {
    QDateTime from;
    QDateTime to;
};

// Appends the occurrences of a recurring event that fall within the window
void expandRecurrences(icalcomponent* c, const icalproperty* rruleProp, const CalendarEvent& base,
    const QSet<QString>& overridden, const Window& window, QList<CalendarEvent>& events) {
    const auto exdates = excludedDates(c);
    const auto uid = text(icalcomponent_get_uid(c));
    const qint64 length = base.start.secsTo(base.end);

    // libical 4 hands out the rule by pointer, libical 3 (eg. nixpkgs) by value
#if ICAL_MAJOR_VERSION >= 4
    auto* rule = icalproperty_get_rrule(rruleProp);
#else
    const auto rule = icalproperty_get_rrule(rruleProp);
#endif
    auto* it = icalrecur_iterator_new(rule, icalcomponent_get_dtstart(c));
    if (!it)
        return;

    int n = 0;
    for (auto next = icalrecur_iterator_next(it); !icaltime_is_null_time(next) && n < k_maxOccurrences;
        next = icalrecur_iterator_next(it), ++n) {
        const auto start = toDateTime(next);
        if (start >= window.to)
            break;
        const auto end = start.addSecs(length);
        if (end <= window.from)
            continue;
        const auto key = start.toSecsSinceEpoch();
        if (exdates.contains(key) || overridden.contains(occurrenceKey(uid, key)))
            continue;

        auto event = base;
        event.start = start;
        event.end = end;
        events << event;
    }
    icalrecur_iterator_free(it);
}

// Parses one feed and expands its recurring events within the window
QList<CalendarEvent> parseFeed(
    const QByteArray& data, const QString& source, const QColor& colour, const Window& window) {
    QList<CalendarEvent> events;

    icalcomponent* root = icalparser_parse_string(data.constData());
    if (!root)
        return events;

    const auto overridden = overriddenInstances(root);

    for (auto* c = icalcomponent_get_first_component(root, ICAL_VEVENT_COMPONENT); c;
        c = icalcomponent_get_next_component(root, ICAL_VEVENT_COMPONENT)) {
        if (icalcomponent_get_status(c) == ICAL_STATUS_CANCELLED)
            continue;
        if (icaltime_is_null_time(icalcomponent_get_dtstart(c)))
            continue;

        const auto base = baseEvent(c, source, colour);
        const auto* rruleProp = icalcomponent_get_first_property(c, ICAL_RRULE_PROPERTY);
        const bool isOverride = !icaltime_is_null_time(icalcomponent_get_recurrenceid(c));
        if (rruleProp && !isOverride)
            expandRecurrences(c, rruleProp, base, overridden, window, events);
        else if (base.end > window.from && base.start < window.to)
            events << base;
    }

    icalcomponent_free(root);
    return events;
}

} // namespace

CalendarEvents::CalendarEvents(QObject* parent)
    : QObject(parent)
    , m_manager(new QNetworkAccessManager(this)) {
    m_timer.setInterval(std::chrono::minutes(m_refreshInterval));
    connect(&m_timer, &QTimer::timeout, this, &CalendarEvents::refresh);
}

QVariantList CalendarEvents::sources() const {
    return m_sources;
}

void CalendarEvents::setSources(const QVariantList& sources) {
    if (m_sources == sources)
        return;
    m_sources = sources;
    emit sourcesChanged();
    refresh();
}

QString CalendarEvents::cacheDir() const {
    return m_cacheDir;
}

void CalendarEvents::setCacheDir(const QString& dir) {
    if (m_cacheDir == dir)
        return;
    m_cacheDir = dir;
    emit cacheDirChanged();
}

int CalendarEvents::refreshInterval() const {
    return m_refreshInterval;
}

void CalendarEvents::setRefreshInterval(int minutes) {
    minutes = std::max(5, minutes);
    if (m_refreshInterval == minutes)
        return;
    m_refreshInterval = minutes;
    m_timer.setInterval(std::chrono::minutes(minutes));
    emit refreshIntervalChanged();
}

bool CalendarEvents::loading() const {
    return m_loading;
}

int CalendarEvents::revision() const {
    return m_revision;
}

int CalendarEvents::count() const {
    return static_cast<int>(m_events.size());
}

QString CalendarEvents::cachePath(const QString& url) const {
    // Hash the url so the secret token in it never ends up in a filename
    const auto hash = QCryptographicHash::hash(url.toUtf8(), QCryptographicHash::Sha1).toHex();
    return u"%1/%2.ics"_s.arg(m_cacheDir, QString::fromLatin1(hash));
}

void CalendarEvents::refresh() {
    const int generation = ++m_generation;
    m_feeds.clear();

    for (const auto& value : std::as_const(m_sources)) {
        const auto map = value.toMap();
        auto url = map.value(u"url"_s).toString().trimmed();
        if (url.isEmpty())
            continue;
        if (url.startsWith(u"webcal://"_s))
            url.replace(0, 6, u"https"_s);
        m_feeds << Feed{
            .name = map.value(u"name"_s).toString(),
            .url = url,
            .colour = QColor(map.value(u"colour"_s).toString()),
            .data = {},
        };
    }

    m_pending = static_cast<int>(m_feeds.size());
    if (m_pending == 0) {
        m_events.clear();
        m_timer.stop();
        ++m_revision;
        emit revisionChanged();
        setLoading(false);
        return;
    }

    setLoading(true);
    m_timer.start();

    int index = 0;
    for (const auto& feed : std::as_const(m_feeds)) {
        QNetworkRequest request{ QUrl(feed.url) };
        request.setTransferTimeout(20000);
        auto* reply = m_manager->get(request);
        connect(reply, &QNetworkReply::finished, this, [this, reply, index, generation] {
            reply->deleteLater();
            if (generation == m_generation)
                feedReplied(reply, index, generation);
        });
        ++index;
    }
}

void CalendarEvents::feedReplied(QNetworkReply* reply, int index, int generation) {
    auto& feed = m_feeds[index];
    const auto path = cachePath(feed.url);
    if (reply->error() == QNetworkReply::NoError) {
        feed.data = reply->readAll();
        if (!m_cacheDir.isEmpty() && QDir().mkpath(m_cacheDir)) {
            QFile file(path);
            if (file.open(QIODevice::WriteOnly))
                file.write(feed.data);
        }
    } else {
        // Never log the url, it usually contains a private token
        qCWarning(lcCalendar) << "Failed to fetch calendar" << feed.name << "-" << reply->errorString()
                              << "(using the cached copy if there is one)";
        QFile file(path);
        if (file.open(QIODevice::ReadOnly))
            feed.data = file.readAll();
    }

    if (--m_pending == 0)
        fetched(generation);
}

void CalendarEvents::fetched(int generation) {
    const auto feeds = m_feeds;
    const auto today = QDate::currentDate();
    const Window window{
        .from = today.addDays(-k_windowDaysBack).startOfDay(),
        .to = today.addDays(k_windowDaysAhead).startOfDay(),
    };

    auto* watcher = new QFutureWatcher<QList<CalendarEvent>>(this);
    connect(watcher, &QFutureWatcher<QList<CalendarEvent>>::finished, this, [this, watcher, generation] {
        watcher->deleteLater();
        if (generation != m_generation)
            return;
        m_events = watcher->result();
        ++m_revision;
        emit revisionChanged();
        setLoading(false);
    });
    watcher->setFuture(QtConcurrent::run([feeds, window] {
        QList<CalendarEvent> events;
        for (const auto& feed : feeds)
            if (!feed.data.isEmpty())
                events << parseFeed(feed.data, feed.name, feed.colour, window);
        std::ranges::sort(events, [](const auto& a, const auto& b) {
            return a.start < b.start;
        });
        return events;
    }));
}

void CalendarEvents::setLoading(bool loading) {
    if (m_loading == loading)
        return;
    m_loading = loading;
    emit loadingChanged();
}

QVariantMap CalendarEvents::toVariant(const CalendarEvent& event) {
    return {
        { u"title"_s, event.title },
        { u"location"_s, event.location },
        { u"source"_s, event.source },
        { u"colour"_s, event.colour },
        { u"start"_s, event.start },
        { u"end"_s, event.end },
        { u"allDay"_s, event.allDay },
    };
}

QVariantList CalendarEvents::eventsForDay(const QDate& day) const {
    const auto start = day.startOfDay();
    const auto end = day.addDays(1).startOfDay();

    QVariantList out;
    for (const auto& event : m_events) {
        if (event.start >= end)
            break;
        if (event.end > start || (event.start == event.end && event.start >= start))
            out << toVariant(event);
    }
    return out;
}

QVariantMap CalendarEvents::coloursForMonth(int year, int month) const {
    const QDate first(year, month, 1);
    const auto start = first.startOfDay();
    const auto end = first.addMonths(1).startOfDay();

    QMap<int, QStringList> days;
    for (const auto& event : m_events) {
        if (event.start >= end)
            break;
        if (event.end <= start && event.start != event.end)
            continue;

        // Multi-day events mark every day they cover
        auto day = std::max(event.start, start).date();
        const auto lastInstant = event.end > event.start ? event.end.addSecs(-1) : event.start;
        const auto last = std::min(lastInstant, end.addSecs(-1)).date();
        for (; day <= last; day = day.addDays(1)) {
            auto& colours = days[day.day()];
            const auto name = event.colour.isValid() ? event.colour.name() : QString();
            if (!colours.contains(name))
                colours << name;
        }
    }

    QVariantMap out;
    for (auto it = days.cbegin(); it != days.cend(); ++it)
        out.insert(QString::number(it.key()), it.value());
    return out;
}

QVariantList CalendarEvents::upcoming(int limit) const {
    const auto now = QDateTime::currentDateTime();
    QVariantList out;
    for (const auto& event : m_events) {
        if (event.end <= now)
            continue;
        out << toVariant(event);
        if (out.size() >= limit)
            break;
    }
    return out;
}

} // namespace caelestia::shell::services
