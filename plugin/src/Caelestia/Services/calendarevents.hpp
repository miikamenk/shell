#pragma once

#include <qcolor.h>
#include <qdatetime.h>
#include <qnetworkaccessmanager.h>
#include <qnetworkreply.h>
#include <qobject.h>
#include <qqmlintegration.h>
#include <qtimer.h>
#include <qvariant.h>

namespace caelestia::shell::services {

struct CalendarEvent {
    QString title;
    QString location;
    QString source;
    QColor colour;
    QDateTime start;
    QDateTime end;
    bool allDay = false;
};

// Read-only events from ICS feeds (e.g. Google Calendar's secret address). Feeds are cached
// on disk so the last copy is used offline, and recurring events are expanded on a worker
// thread for a window around today.
class CalendarEvents : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    // [{ name, url, colour }]
    Q_PROPERTY(QVariantList sources READ sources WRITE setSources NOTIFY sourcesChanged)
    Q_PROPERTY(QString cacheDir READ cacheDir WRITE setCacheDir NOTIFY cacheDirChanged)
    // Minutes between refetches
    Q_PROPERTY(int refreshInterval READ refreshInterval WRITE setRefreshInterval NOTIFY refreshIntervalChanged)
    Q_PROPERTY(bool loading READ loading NOTIFY loadingChanged)
    // Bumped whenever the events change, so bindings can depend on it
    Q_PROPERTY(int revision READ revision NOTIFY revisionChanged)
    Q_PROPERTY(int count READ count NOTIFY revisionChanged)

public:
    explicit CalendarEvents(QObject* parent = nullptr);

    [[nodiscard]] QVariantList sources() const;
    void setSources(const QVariantList& sources);
    [[nodiscard]] QString cacheDir() const;
    void setCacheDir(const QString& dir);
    [[nodiscard]] int refreshInterval() const;
    void setRefreshInterval(int minutes);
    [[nodiscard]] bool loading() const;
    [[nodiscard]] int revision() const;
    [[nodiscard]] int count() const;

    Q_INVOKABLE void refresh();
    // Events overlapping the given local day, sorted by start
    [[nodiscard]] Q_INVOKABLE QVariantList eventsForDay(const QDate& day) const;
    // Distinct event colours on each day of the month (keys are day numbers), for dots
    [[nodiscard]] Q_INVOKABLE QVariantMap coloursForMonth(int year, int month) const;
    // Events that haven't ended yet, soonest first
    [[nodiscard]] Q_INVOKABLE QVariantList upcoming(int limit) const;

signals:
    void sourcesChanged();
    void cacheDirChanged();
    void refreshIntervalChanged();
    void loadingChanged();
    void revisionChanged();

private:
    struct Feed {
        QString name;
        QString url;
        QColor colour;
        QByteArray data;
    };

    [[nodiscard]] QString cachePath(const QString& url) const;
    void feedReplied(QNetworkReply* reply, int index, int generation);
    void fetched(int generation);
    void setLoading(bool loading);
    [[nodiscard]] static QVariantMap toVariant(const CalendarEvent& event);

    QNetworkAccessManager* m_manager;
    QTimer m_timer;
    QVariantList m_sources;
    QString m_cacheDir;
    int m_refreshInterval = 30;
    bool m_loading = false;
    int m_revision = 0;
    int m_generation = 0;
    int m_pending = 0;
    QList<Feed> m_feeds;
    QList<CalendarEvent> m_events;
};

} // namespace caelestia::shell::services
