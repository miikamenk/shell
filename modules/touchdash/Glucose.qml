pragma Singleton

import QtQuick
import Quickshell
import Caelestia

// CGM readings from a Nightscout server, polled once a minute. Shared by the touch
// dashboard, the bar, the top dashboard and the lock screen.
// Uses a read-only access token (Nightscout > Admin tools > Subjects, role "readable"),
// never the API secret.
Singleton {
    id: root

    readonly property bool configured: TouchDashConfig.nightscoutUrl !== "" && TouchDashConfig.showGlucose
    readonly property bool mmol: TouchDashConfig.glucoseUnit !== "mgdl"

    property real sgv: NaN // mg/dL
    property real delta: NaN // mg/dL change over the last 5 minutes
    property string direction
    property double readingTime: 0 // ms since epoch
    property string error
    property double now: Date.now()
    // Last 24 h of readings, oldest first: { t: ms, sgv: mg/dL, direction }
    property var history: []
    readonly property int historyHours: 24
    property bool pending
    property int generation

    readonly property bool hasReading: !isNaN(sgv)
    readonly property int minutesAgo: hasReading ? Math.max(0, Math.floor((now - readingTime) / 60000)) : -1
    readonly property bool stale: minutesAgo < 0 || minutesAgo >= 15

    // low/high bounds follow the usual 3.9 / 10.0 mmol/L target range
    readonly property string level: !hasReading ? "none" : sgv < 54 ? "urgentLow" : sgv < 70 ? "low" : sgv > 250 ? "urgentHigh" : sgv > 180 ? "high" : "inRange"

    readonly property string valueText: hasReading ? format(sgv) : "--"
    readonly property string deltaText: isNaN(delta) ? "" : (delta >= 0 ? "+" : "−") + format(Math.abs(delta))
    readonly property string unitText: mmol ? "mmol/L" : "mg/dL"

    readonly property string trendIcon: ({
            DoubleUp: "keyboard_double_arrow_up",
            SingleUp: "arrow_upward",
            FortyFiveUp: "north_east",
            Flat: "arrow_forward",
            FortyFiveDown: "south_east",
            SingleDown: "arrow_downward",
            DoubleDown: "keyboard_double_arrow_down"
        })[direction] ?? "question_mark"

    function format(mgdl: real): string {
        if (!mmol)
            return Math.round(mgdl).toString();
        return (mgdl / 18.0182).toFixed(1);
    }

    function reload(): void {
        now = Date.now();
        if (!configured || pending)
            return;

        // First fetch pulls the whole window, later ones only what's new since the last reading
        const since = history.length ? history[history.length - 1].t : now - historyHours * 3600000;
        const base = TouchDashConfig.nightscoutUrl.replace(/\/+$/, "");
        const token = TouchDashConfig.nightscoutToken;
        const url = `${base}/api/v1/entries/sgv.json?count=5000&find%5Bdate%5D%5B%24gt%5D=${since}${token ? `&token=${encodeURIComponent(token)}` : ""}`;

        const gen = generation;
        pending = true;
        Requests.get(url, text => {
            if (gen !== root.generation)
                return;
            pending = false;
            let entries;
            try {
                entries = JSON.parse(text);
            } catch (e) {
                root.error = qsTr("Bad response");
                return;
            }
            root.error = "";
            if (!Array.isArray(entries))
                return;

            const cutoff = Date.now() - root.historyHours * 3600000;
            const fresh = entries.filter(e => e.sgv > 0 && e.date > since).map(e => ({
                        t: Number(e.date),
                        sgv: Number(e.sgv),
                        direction: e.direction ?? ""
                    }));
            if (fresh.length || root.history.some(r => r.t < cutoff))
                root.history = root.history.concat(fresh).filter(r => r.t >= cutoff).sort((a, b) => a.t - b.t);
            root.applyLatest();
        }, err => {
            if (gen !== root.generation)
                return;
            pending = false;
            root.error = err;
        });
    }

    function applyLatest(): void {
        const latest = history[history.length - 1];
        if (!latest) {
            sgv = NaN;
            return;
        }

        sgv = latest.sgv;
        direction = latest.direction;
        readingTime = latest.t;

        // Delta over ~5 minutes like Nightscout shows it, whatever the sensor's interval
        let prev = null;
        for (let i = history.length - 2; i >= 0; i--) {
            const gap = latest.t - history[i].t;
            if (gap >= 4 * 60000) {
                prev = gap <= 11 * 60000 ? history[i] : null;
                break;
            }
        }
        delta = prev ? (latest.sgv - prev.sgv) * 5 * 60000 / (latest.t - prev.t) : NaN;
    }

    // Readings from the last `hours`, oldest first
    function recent(hours: real): var {
        const cutoff = now - hours * 3600000;
        return history.filter(r => r.t >= cutoff);
    }

    // Settings load one property at a time, so wait for them to settle and drop
    // any answer to a request made with the old ones
    function resetAndReload(): void {
        generation++;
        pending = false;
        history = [];
        sgv = NaN;
        settle.restart();
    }

    onConfiguredChanged: resetAndReload()

    Connections {
        target: TouchDashConfig

        function onNightscoutUrlChanged(): void {
            root.resetAndReload();
        }

        function onNightscoutTokenChanged(): void {
            root.resetAndReload();
        }
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: root.reload()
    }

    Timer {
        running: root.configured
        repeat: true
        triggeredOnStart: true
        interval: 60000
        onTriggered: root.reload()
    }
}
