pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.utils

// File search for the launcher's file prefix, backed by fd or plocate. Searches
// are debounced and only one process runs at a time.
Singleton {
    id: root

    property string term
    property string runningTerm
    property list<var> results: []
    readonly property bool busy: proc.running || debounce.running

    readonly property string searchRoot: Paths.absolutePath(GlobalConfig.launcher.fileSearch.root || "~")

    // Shown in place of results while nothing has matched yet
    readonly property var placeholder: ({
            name: root.busy ? Tr.tr("Searching...") : root.term.trim() ? Tr.tr("No files found") : Tr.tr("Search files"),
            desc: root.term.trim() ? Paths.shortenHome(root.searchRoot) : Tr.tr("Enter opens, Shift+Enter opens the containing folder"),
            icon: root.busy ? "hourglass_empty" : root.term.trim() ? "search_off" : "search",
            onClicked: () => {}
        })

    function iconFor(name: string, isDir: bool): string {
        if (isDir)
            return "folder";
        const ext = name.includes(".") ? name.slice(name.lastIndexOf(".") + 1).toLowerCase() : "";
        if (["png", "jpg", "jpeg", "gif", "webp", "svg", "bmp", "avif", "heic"].includes(ext))
            return "image";
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext))
            return "movie";
        if (["mp3", "flac", "ogg", "opus", "wav", "m4a"].includes(ext))
            return "audio_file";
        if (ext === "pdf")
            return "picture_as_pdf";
        if (["zip", "tar", "gz", "xz", "zst", "7z", "rar", "bz2"].includes(ext))
            return "folder_zip";
        if (["qml", "js", "ts", "py", "rs", "c", "cpp", "h", "hpp", "go", "java", "sh", "fish", "lua", "json", "toml", "yaml", "yml", "html", "css"].includes(ext))
            return "code";
        if (["txt", "md", "rst", "org", "log", "conf", "ini"].includes(ext))
            return "description";
        return "draft";
    }

    function makeResult(path: string): var {
        const isDir = path.endsWith("/");
        const clean = isDir ? path.slice(0, -1) : path;
        const slash = clean.lastIndexOf("/");
        const name = clean.slice(slash + 1);
        const dir = clean.slice(0, slash) || "/";

        return {
            name,
            desc: Paths.shortenHome(dir),
            icon: iconFor(name, isDir),
            path: clean,
            onClicked: (list, alt) => {
                list.screenState.launcher = false;
                Quickshell.execDetached(["xdg-open", alt ? dir : clean]);
            }
        };
    }

    function start(): void {
        const words = term.trim().split(/\s+/).filter(w => w);
        if (words.length === 0) {
            results = [];
            return;
        }

        const conf = GlobalConfig.launcher.fileSearch;
        const max = Math.max(1, conf.maxResults);
        runningTerm = term;

        if (conf.backend === "plocate") {
            // plocate matches each word anywhere in the path, so ask for extra and filter to the root
            proc.command = ["plocate", "-i", "-l", `${max * 4}`, "--", ...words];
        } else {
            const escaped = words.map(w => w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"));
            proc.command = ["fd", "-i", "--absolute-path", "--max-results", `${max}`, ...(conf.hidden ? ["--hidden"] : []), "--", escaped.join(".*"), searchRoot];
        }
        proc.running = true;
    }

    onTermChanged: {
        if (!term.trim()) {
            debounce.stop();
            results = [];
        } else {
            debounce.restart();
        }
    }

    Timer {
        id: debounce

        interval: 150
        onTriggered: {
            // When stopping a running search, onExited picks up the newest term
            if (proc.running)
                proc.running = false;
            else
                root.start();
        }
    }

    Process {
        id: proc

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.runningTerm !== root.term)
                    return;

                const conf = GlobalConfig.launcher.fileSearch;
                let paths = text.split("\n").filter(p => p);
                if (conf.backend === "plocate")
                    paths = paths.filter(p => p.startsWith(root.searchRoot) && (conf.hidden || !p.slice(root.searchRoot.length).includes("/.")));
                root.results = paths.slice(0, conf.maxResults).map(p => root.makeResult(p));
            }
        }
        onExited: {
            if (root.runningTerm !== root.term && root.term.trim() && !debounce.running)
                root.start();
        }
    }
}
