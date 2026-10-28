pragma Singleton

import "../utils/scripts/fzf.js" as Fzf
import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Emoji, kaomoji and symbol data for the picker. The data file is only read the
// first time something asks for it.
Singleton {
    id: root

    property bool wanted
    readonly property bool loaded: data.loaded

    property list<string> groups: []
    property list<var> emojis: []
    property list<var> kaomoji: []
    property list<var> symbols: []

    property list<string> recent: []
    // -1 for the default yellow, 0-4 for light to dark
    property int skinTone: -1

    readonly property var emojiFinder: new Fzf.Finder([...emojis, ...symbols], {
        selector: e => `${e.name} ${e.keywords}`
    })
    readonly property var kaomojiFinder: new Fzf.Finder(kaomoji, {
        selector: e => e.keywords
    })

    function load(): void {
        wanted = true;
    }

    function withTone(entry: var): string {
        return skinTone >= 0 && entry.tones ? entry.tones[skinTone] : entry.text;
    }

    // category: "recent", "kaomoji", "symbols" or a group index
    function query(search: string, category: var): var {
        search = search.trim();
        if (category === "kaomoji")
            return search ? kaomojiFinder.find(search).map(r => r.item) : kaomoji;
        if (search)
            return emojiFinder.find(search).map(r => r.item);
        if (category === "recent") {
            const lookup = new Map([...emojis, ...symbols].map(e => [e.text, e]));
            return recent.map(t => lookup.get(t) ?? {
                    text: t,
                    name: "",
                    keywords: ""
                });
        }
        if (category === "symbols")
            return symbols;
        return emojis.filter(e => e.group === category);
    }

    function use(text: string, paste: bool): void {
        recent = [text, ...recent.filter(r => r !== text)].slice(0, 40);
        save();
        if (paste)
            Quickshell.execDetached(["sh", "-c", `printf %s "$1" | wl-copy; sleep 0.2; wtype -- "$1"`, "sh", text]);
        else
            Quickshell.clipboardText = text;
    }

    function setSkinTone(tone: int): void {
        skinTone = tone;
        save();
    }

    function save(): void {
        state.setText(JSON.stringify({
            recent: root.recent,
            skinTone: root.skinTone
        }));
    }

    FileView {
        id: data

        property bool loaded

        path: root.wanted ? Quickshell.shellPath("assets/emoji.json") : ""
        onLoaded: {
            const json = JSON.parse(text());
            root.groups = json.groups;
            root.emojis = json.emojis.map(([text, name, keywords, group, tones]) => ({
                        text,
                        name,
                        keywords,
                        group,
                        tones
                    }));
            root.kaomoji = json.kaomoji.map(([text, keywords]) => ({
                        text,
                        name: "",
                        keywords
                    }));
            root.symbols = json.symbols.map(([text, name]) => ({
                        text,
                        name,
                        keywords: ""
                    }));
            loaded = true;
        }
    }

    FileView {
        id: state

        printErrors: false
        path: root.wanted ? `${Paths.state}/emoji.json` : ""
        onLoaded: {
            try {
                const json = JSON.parse(text());
                root.recent = json.recent.filter(r => typeof r === "string");
                root.skinTone = json.skinTone ?? -1;
            } catch (e) {}
        }
    }
}
