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
constexpr int WindowDaysBack = 186;
constexpr int WindowDaysAhead = 186;
// Guards against pathological rules (FREQ=SECONDLY and friends)
constexpr int MaxOccurrences = 2000;

QDateTime toDateTime(const icaltimetype& t) {
    if (icaltime_is_date(t))
        return QDate(t.year, t.month, t.day).startOfDay();
    if (!t.zone) // Floating time, which means local time
        return { QDate(t.year, t.month, t.day), QTime(t.hour, t.minute, t.second) };
    // icaltime_as_timet_with_zone doesn't convert from the time's own zone, so convert explicitly
    return QDateTime::fromSecsSinceEpoch(icaltime_as_timet(icaltime_convert_to_zone(t, icaltimezone_get_utc_timezone())));
}

QString text(const char* value) {
    return value ? QString::fromUtf8(value).trimmed() : QString();
}

// Parses one feed and expands its recurring events within [from, to)
QList<CalendarEvent> parseFeed(
    const QByteArray& data, const QString& source, const QColor& colour, const QDateTime& from, const QDateTime& to) {
    QList<CalendarEvent> events;

    icalcomponent* root = icalparser_parse_string(data.constData());
    if (!root)
        return events;

    // Instances moved or edited individually: skip them when expanding the master event
    QSet<QString> overridden;
    for (auto* c = icalcomponent_get_first_component(root, ICAL_VEVENT_COMPONENT); c;
         c = icalcomponent_get_next_component(root, ICAL_VEVENT_COMPONENT)) {
        const auto rid = icalcomponent_get_recurrenceid(c);
        if (!icaltime_is_null_time(rid))
            overridden.insert(u"%1|%2"_s.arg(text(icalcomponent_get_uid(c))).arg(toDateTime(rid).toSecsSinceEpoch()));
    }

    for (auto* c = icalcomponent_get_first_component(root, ICAL_VEVENT_COMPONENT); c;
         c = icalcomponent_get_next_component(root, ICAL_VEVENT_COMPONENT)) {
        const auto status = icalcomponent_get_status(c);
        if (status == ICAL_STATUS_CANCELLED)
            continue;

        const auto dtstart = icalcomponent_get_dtstart(c);
        if (icaltime_is_null_time(dtstart))
            continue;
        const auto dtend = icalcomponent_get_dtend(c);

        CalendarEvent base;
        base.title = text(icalcomponent_get_summary(c));
        base.location = text(icalcomponent_get_location(c));
        base.source = source;
        base.colour = colour;
        base.allDay = icaltime_is_date(dtstart);
        base.start = toDateTime(dtstart);
        base.end = icaltime_is_null_time(dtend) ? (base.allDay ? base.start.addDays(1) : base.start) : toDateTime(dtend);
        const qint64 length = base.start.secsTo(base.end);

        auto* rruleProp = icalcomponent_get_first_property(c, ICAL_RRULE_PROPERTY);
        const bool isOverride = !icaltime_is_null_time(icalcomponent_get_recurrenceid(c));
        if (!rruleProp || isOverride) {
            if (base.end > from && base.start < to)
                events << base;
            continue;
        }

        QSet<qint64> exdates;
        for (auto* p = icalcomponent_get_first_property(c, ICAL_EXDATE_PROPERTY); p;
             p = icalcomponent_get_next_property(c, ICAL_EXDATE_PROPERTY))
            exdates.insert(toDateTime(icalproperty_get_datetime_with_component(p, c)).toSecsSinceEpoch());

        const QString uid = text(icalcomponent_get_uid(c));
        auto* rule = icalproperty_get_rrule(rruleProp);
        auto* it = icalrecur_iterator_new(rule, dtstart);
        if (!it)
            continue;

        int n = 0;
        for (auto next = icalrecur_iterator_next(it); !icaltime_is_null_time(next) && n < MaxOccurrences;
             next = icalrecur_iterator_next(it), ++n) {
            const auto start = toDateTime(next);
            if (start >= to)
                break;
            const auto end = start.addSecs(length);
            if (end <= from)
                continue;
            const auto key = start.toSecsSinceEpoch();
            if (exdates.contains(key) || overridden.contains(u"%1|%2"_s.arg(uid).arg(key)))
                continue;

            auto event = base;
            event.start = start;
            event.end = end;
            events << event;
        }
        icalrecur_iterator_free(it);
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
        m_feeds << Feed{ map.value(u"name"_s).toString(), url, QColor(map.value(u"colour"_s).toString()), {} };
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

    for (int i = 0; i < m_feeds.size(); ++i) {
        QNetworkRequest request{ QUrl(m_feeds[i].url) };
        request.setTransferTimeout(20000);
        auto* reply = m_manager->get(request);
        connect(reply, &QNetworkReply::finished, this, [this, reply, i, generation] {
            reply->deleteLater();
            if (generation != m_generation)
                return;

            auto& feed = m_feeds[i];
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
        });
    }
}

void CalendarEvents::fetched(int generation) {
    const auto feeds = m_feeds;
    const auto today = QDate::currentDate();
    const auto from = today.addDays(-WindowDaysBack).startOfDay();
    const auto to = today.addDays(WindowDaysAhead).startOfDay();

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
    watcher->setFuture(QtConcurrent::run([feeds, from, to] {
        QList<CalendarEvent> events;
        for (const auto& feed : feeds)
            if (!feed.data.isEmpty())
                events << parseFeed(feed.data, feed.name, feed.colour, from, to);
        std::sort(events.begin(), events.end(), [](const auto& a, const auto& b) {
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
