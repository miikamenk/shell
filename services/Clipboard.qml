pragma Singleton

import "../utils/scripts/fzf.js" as Fzf
import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// cliphist-backed clipboard history. The list is only read while someone is
// looking at it; wl-paste hooks call markDirty() over ipc on every copy.
Singleton {
    id: root

    readonly property string thumbDir: `${Paths.cache}/cliphist`

    property list<var> entries: []
    property list<string> pins: []
    property bool dirty: true
    property bool watched
    property bool pendingRefresh

    readonly property var finder: new Fzf.Finder(entries, {
        selector: e => e.text
    })

    function markDirty(): void {
        dirty = true;
        if (watched)
            refresh();
    }

    function refresh(): void {
        if (listProc.running) {
            pendingRefresh = true;
            return;
        }
        dirty = false;
        listProc.running = true;
    }

    function query(search: string): var {
        search = search.trim();
        const pinned = pins.map(text => ({
                    id: "",
                    text,
                    isImage: false,
                    pinned: true
                }));

        if (!search)
            return [...pinned, ...entries.filter(e => !pins.includes(e.text))];

        const lower = search.toLowerCase();
        return [...pinned.filter(p => p.text.toLowerCase().includes(lower)), ...finder.find(search).map(r => r.item).filter(e => !pins.includes(e.text))];
    }

    function thumbnail(entry: var): string {
        return `${thumbDir}/${entry.id}.png`;
    }

    function copy(entry: var, paste: bool): void {
        const pasteCmd = paste ? "sleep 0.2; wtype -M ctrl -k v -m ctrl" : "true";
        if (entry.id)
            Quickshell.execDetached(["sh", "-c", `cliphist decode "$1" | wl-copy && ${pasteCmd}`, "sh", entry.id]);
        else
            Quickshell.execDetached(["sh", "-c", `printf %s "$1" | wl-copy && ${pasteCmd}`, "sh", entry.text]);
    }

    function remove(entry: var): void {
        if (entry.pinned) {
            togglePin(entry);
            return;
        }
        entries = entries.filter(e => e.id !== entry.id);
        Quickshell.execDetached(["sh", "-c", `printf '%s\t%s' "$1" "$2" | cliphist delete; rm -f "$3"`, "sh", entry.id, entry.raw, thumbnail(entry)]);
    }

    function wipe(): void {
        entries = [];
        Quickshell.execDetached(["sh", "-c", `cliphist wipe; rm -rf "$1"`, "sh", thumbDir]);
    }

    function togglePin(entry: var): void {
        if (entry.isImage)
            return;
        pins = pins.includes(entry.text) ? pins.filter(p => p !== entry.text) : [entry.text, ...pins];
        storage.setText(JSON.stringify({
            pins: root.pins
        }));
    }

    function parse(text: string): var {
        const imageRe = /^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$/;
        const out = [];
        for (const line of text.split("\n")) {
            const tab = line.indexOf("\t");
            if (tab < 0)
                continue;
            const raw = line.slice(tab + 1);
            const image = raw.match(imageRe);
            out.push({
                id: line.slice(0, tab),
                raw,
                text: image ? `${image[2].toUpperCase()} ${image[3]}×${image[4]} · ${image[1]}` : raw,
                isImage: !!image,
                imageWidth: image ? parseInt(image[3]) : 0,
                imageHeight: image ? parseInt(image[4]) : 0,
                pinned: false
            });
        }
        return out;
    }

    onWatchedChanged: {
        if (watched && dirty)
            refresh();
    }

    Process {
        id: listProc

        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = root.parse(text);

                // Drop thumbnails for entries that have fallen out of the history
                const ids = root.entries.filter(e => e.isImage).map(e => e.id).join(" ");
                Quickshell.execDetached(["sh", "-c", `cd "$1" 2>/dev/null || exit 0; for f in *.png; do case " $2 " in *" \${f%.png} "*) ;; *) rm -f "$f" ;; esac; done`, "sh", root.thumbDir, ids]);
            }
        }
        onExited: {
            if (root.pendingRefresh) {
                root.pendingRefresh = false;
                root.refresh();
            }
        }
    }

    FileView {
        id: storage

        printErrors: false
        path: `${Paths.state}/clipboard.json`
        onLoaded: {
            try {
                root.pins = JSON.parse(text()).pins.filter(p => typeof p === "string");
            } catch (e) {
                root.pins = [];
            }
        }
    }
}
