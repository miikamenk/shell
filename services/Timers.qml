pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.utils

// Countdown timers, a stopwatch and a pomodoro cycle. Everything is stored as
// timestamps so it carries on across shell reloads, and the clock only ticks
// while something is running.
Singleton {
    id: root

    // [{ id, name, duration, endsAt, remaining }]; endsAt is 0 while paused or done
    property list<var> timers: []
    property real stopwatchStartedAt: 0
    property real stopwatchElapsed: 0
    property list<real> laps: []

    // idle | work | short | long
    property string pomodoroPhase: "idle"
    property real pomodoroEndsAt: 0
    property real pomodoroRemaining: 0
    property int pomodoroCycle: 0

    property real now: Date.now()
    property bool loaded

    readonly property bool stopwatchRunning: stopwatchStartedAt > 0
    readonly property real stopwatchTime: stopwatchElapsed + (stopwatchRunning ? now - stopwatchStartedAt : 0)
    readonly property bool pomodoroRunning: pomodoroEndsAt > 0
    readonly property real pomodoroLeft: pomodoroRunning ? Math.max(0, pomodoroEndsAt - now) : pomodoroRemaining
    readonly property list<var> runningTimers: timers.filter(t => t.endsAt > 0)
    readonly property bool anyRunning: runningTimers.length > 0 || stopwatchRunning || pomodoroRunning

    // What the bar shows: the countdown finishing soonest, else pomodoro, else the stopwatch
    readonly property var soonest: {
        const items = runningTimers.map(t => ({
                    left: t.endsAt - now,
                    icon: "timer"
                }));
        if (pomodoroRunning)
            items.push({
                left: pomodoroLeft,
                icon: pomodoroPhase === "work" ? "self_improvement" : "coffee"
            });
        items.sort((a, b) => a.left - b.left);
        if (items.length > 0)
            return items[0];
        if (stopwatchRunning)
            return {
                left: stopwatchTime,
                icon: "timer_play"
            };
        return null;
    }

    function format(ms: real, withTenths: bool): string {
        const total = Math.max(0, Math.floor(ms / 1000));
        const h = Math.floor(total / 3600);
        const m = Math.floor(total / 60) % 60;
        const s = total % 60;
        const pad = n => `${n}`.padStart(2, "0");
        const base = h > 0 ? `${h}:${pad(m)}:${pad(s)}` : `${pad(m)}:${pad(s)}`;
        return withTenths ? `${base}.${Math.floor(ms % 1000 / 100)}` : base;
    }

    // Accepts "90", "5m", "1h30m", "25:00" or "1:30:00"; bare numbers are minutes
    function parseDuration(text: string): real {
        text = text.trim().toLowerCase();
        if (/^\d+(\.\d+)?$/.test(text))
            return parseFloat(text) * 60000;
        if (/^\d+(:\d{1,2}){1,2}$/.test(text)) {
            const parts = text.split(":").map(n => parseInt(n, 10));
            while (parts.length < 3)
                parts.unshift(0);
            return ((parts[0] * 60 + parts[1]) * 60 + parts[2]) * 1000;
        }
        let ms = 0;
        const re = /(\d+(?:\.\d+)?)\s*(h|m|s)/g;
        let match;
        while ((match = re.exec(text)) !== null)
            ms += parseFloat(match[1]) * ({
                    h: 3600000,
                    m: 60000,
                    s: 1000
                })[match[2]];
        return ms;
    }

    // "10m tea" adds a 10 minute timer named tea. Returns whether the text had a valid duration
    function addFromText(text: string): bool {
        text = text.trim();
        const space = text.indexOf(" ");
        const duration = parseDuration(space < 0 ? text : text.slice(0, space));
        if (duration <= 0)
            return false;
        addTimer(duration, space < 0 ? "" : text.slice(space + 1).trim());
        return true;
    }

    function addTimer(duration: real, name: string): void {
        if (duration <= 0)
            return;
        now = Date.now();
        timers = [...timers,
            {
                id: `${now}`,
                name: name || Tr.tr("Timer"),
                duration,
                endsAt: now + duration,
                remaining: duration
            }
        ];
        save();
    }

    function updateTimer(id: string, changes: var): void {
        timers = timers.map(t => t.id === id ? Object.assign({}, t, changes) : t);
        save();
    }

    function toggleTimer(id: string): void {
        now = Date.now();
        const t = timers.find(t => t.id === id);
        if (!t)
            return;
        if (t.endsAt > 0)
            updateTimer(id, {
                endsAt: 0,
                remaining: Math.max(0, t.endsAt - now)
            });
        else
            updateTimer(id, {
                endsAt: now + (t.remaining > 0 ? t.remaining : t.duration),
                remaining: t.remaining > 0 ? t.remaining : t.duration
            });
    }

    function resetTimer(id: string): void {
        const t = timers.find(t => t.id === id);
        if (t)
            updateTimer(id, {
                endsAt: 0,
                remaining: t.duration
            });
    }

    function removeTimer(id: string): void {
        timers = timers.filter(t => t.id !== id);
        save();
    }

    function timerLeft(timer: var): real {
        return timer.endsAt > 0 ? Math.max(0, timer.endsAt - now) : timer.remaining;
    }

    function toggleStopwatch(): void {
        now = Date.now();
        if (stopwatchRunning) {
            stopwatchElapsed += now - stopwatchStartedAt;
            stopwatchStartedAt = 0;
        } else {
            stopwatchStartedAt = now;
        }
        save();
    }

    function lap(): void {
        if (stopwatchRunning) {
            laps = [stopwatchTime, ...laps];
            save();
        }
    }

    function resetStopwatch(): void {
        stopwatchStartedAt = 0;
        stopwatchElapsed = 0;
        laps = [];
        save();
    }

    function phaseLength(phase: string): real {
        const conf = GlobalConfig.services.pomodoro;
        return (phase === "work" ? conf.work : phase === "short" ? conf.shortBreak : conf.longBreak) * 60000;
    }

    function startPhase(phase: string): void {
        now = Date.now();
        pomodoroPhase = phase;
        pomodoroRemaining = phaseLength(phase);
        pomodoroEndsAt = now + pomodoroRemaining;
        save();
    }

    function togglePomodoro(): void {
        now = Date.now();
        if (pomodoroPhase === "idle") {
            pomodoroCycle = 0;
            startPhase("work");
        } else if (pomodoroRunning) {
            pomodoroRemaining = Math.max(0, pomodoroEndsAt - now);
            pomodoroEndsAt = 0;
            save();
        } else {
            pomodoroEndsAt = now + (pomodoroRemaining > 0 ? pomodoroRemaining : phaseLength(pomodoroPhase));
            save();
        }
    }

    function nextPhase(): string {
        if (pomodoroPhase !== "work")
            return "work";
        return (pomodoroCycle + 1) % Math.max(1, GlobalConfig.services.pomodoro.cyclesBeforeLongBreak) === 0 ? "long" : "short";
    }

    function skipPhase(): void {
        if (pomodoroPhase === "work")
            pomodoroCycle++;
        startPhase(nextPhase());
    }

    function stopPomodoro(): void {
        pomodoroPhase = "idle";
        pomodoroEndsAt = 0;
        pomodoroRemaining = 0;
        pomodoroCycle = 0;
        save();
    }

    function alert(title: string, body: string): void {
        Quickshell.execDetached(["notify-send", "-a", "caelestia-shell", "-i", "alarm-symbolic", "-u", "critical", title, body]);
        if (GlobalConfig.services.timerSound)
            Quickshell.execDetached(["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]);
    }

    function tick(): void {
        now = Date.now();

        let changed = false;
        timers = timers.map(t => {
            if (t.endsAt > 0 && t.endsAt <= now) {
                changed = true;
                alert(Tr.tr("Timer finished"), Tr.tr("%1 (%2) is done").arg(t.name).arg(format(t.duration, false)));
                return Object.assign({}, t, {
                    endsAt: 0,
                    remaining: 0
                });
            }
            return t;
        });

        if (pomodoroRunning && pomodoroEndsAt <= now) {
            changed = true;
            const finished = pomodoroPhase;
            if (finished === "work")
                pomodoroCycle++;
            const next = nextPhase();
            alert(finished === "work" ? Tr.tr("Time for a break") : Tr.tr("Back to work"), next === "long" ? Tr.tr("Take a long break") : next === "short" ? Tr.tr("Take a short break") : Tr.tr("Next focus session"));
            if (GlobalConfig.services.pomodoro.autoAdvance) {
                startPhase(next);
            } else {
                pomodoroPhase = next;
                pomodoroEndsAt = 0;
                pomodoroRemaining = phaseLength(next);
            }
        }

        if (changed)
            save();
    }

    function save(): void {
        if (!loaded)
            return;
        storage.setText(JSON.stringify({
            timers: root.timers,
            stopwatch: {
                startedAt: root.stopwatchStartedAt,
                elapsed: root.stopwatchElapsed,
                laps: root.laps
            },
            pomodoro: {
                phase: root.pomodoroPhase,
                endsAt: root.pomodoroEndsAt,
                remaining: root.pomodoroRemaining,
                cycle: root.pomodoroCycle
            }
        }));
    }

    Timer {
        // Faster while the stopwatch shows tenths
        interval: root.stopwatchRunning ? 100 : 1000
        repeat: true
        running: root.anyRunning
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    FileView {
        id: storage

        printErrors: false
        path: `${Paths.state}/timers.json`
        onLoaded: {
            try {
                const json = JSON.parse(text());
                root.timers = json.timers ?? [];
                root.stopwatchStartedAt = json.stopwatch?.startedAt ?? 0;
                root.stopwatchElapsed = json.stopwatch?.elapsed ?? 0;
                root.laps = json.stopwatch?.laps ?? [];
                root.pomodoroPhase = json.pomodoro?.phase ?? "idle";
                root.pomodoroEndsAt = json.pomodoro?.endsAt ?? 0;
                root.pomodoroRemaining = json.pomodoro?.remaining ?? 0;
                root.pomodoroCycle = json.pomodoro?.cycle ?? 0;
            } catch (e) {}
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }
}
