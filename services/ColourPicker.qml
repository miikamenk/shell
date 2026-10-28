pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.I18n
import qs.utils

Singleton {
    id: root

    readonly property alias running: proc.running
    property list<string> history: []

    function pick(): void {
        if (!proc.running)
            proc.running = true;
    }

    function copy(colour: string): void {
        Quickshell.clipboardText = colour;
    }

    function formats(hex: string): var {
        const c = Qt.color(hex);
        const r = Math.round(c.r * 255);
        const g = Math.round(c.g * 255);
        const b = Math.round(c.b * 255);
        const h = Math.round(Math.max(0, c.hslHue) * 360);
        const s = Math.round(c.hslSaturation * 100);
        const l = Math.round(c.hslLightness * 100);
        return {
            hex: hex.toUpperCase(),
            rgb: `rgb(${r}, ${g}, ${b})`,
            hsl: `hsl(${h}, ${s}%, ${l}%)`
        };
    }

    function addToHistory(hex: string): void {
        history = [hex, ...history.filter(h => h !== hex)].slice(0, 10);
        storage.setText(JSON.stringify(history));
    }

    Process {
        id: proc

        command: ["hyprpicker", "-f", "hex"]
        stdout: StdioCollector {
            onStreamFinished: {
                const hex = text.trim();
                if (!/^#[0-9a-fA-F]{6}$/.test(hex))
                    return;

                const f = root.formats(hex);
                root.copy(f.hex);
                root.addToHistory(f.hex);
                Toaster.toast(Tr.tr("Colour copied"), `${f.hex} · ${f.rgb} · ${f.hsl}`, "colorize");
            }
        }
    }

    FileView {
        id: storage

        printErrors: false
        path: `${Paths.state}/colours.json`
        onLoaded: {
            try {
                root.history = JSON.parse(text()).filter(h => typeof h === "string");
            } catch (e) {
                root.history = [];
            }
        }
    }
}
