pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.services
import qs.utils

// Shell commands for the launcher's command prefix, with a short history.
Singleton {
    id: root

    property list<string> history: []

    function run(list: var, command: string, terminal: bool): void {
        command = command.trim();
        if (!command)
            return;

        history = [command, ...history.filter(h => h !== command)].slice(0, 50);
        storage.setText(JSON.stringify(history));

        list.screenState.launcher = false;
        if (terminal)
            Quickshell.execDetached({
                command: [...GlobalConfig.general.apps.terminal, "sh", "-c", `${command}; exec "\${SHELL:-sh}"`],
                workingDirectory: Paths.home
            });
        else
            Quickshell.execDetached({
                command: ["sh", "-c", command],
                workingDirectory: Paths.home
            });
    }

    // Result for the ">todo" action
    function todoResult(text: string): var {
        return {
            name: text.trim() ? Tr.tr("Add \"%1\"").arg(text.trim()) : Tr.tr("Add a todo"),
            desc: Tr.tr("Adds a task to the dashboard planner"),
            icon: "add_task",
            onClicked: list => {
                if (!text.trim())
                    return;
                Notebook.addTodo(text);
                list.screenState.launcher = false;
            }
        };
    }

    function result(command: string, fromHistory: bool): var {
        return {
            name: command,
            desc: fromHistory ? Tr.tr("From history · Shift+Enter runs in a terminal") : Tr.tr("Run command · Shift+Enter runs in a terminal"),
            icon: fromHistory ? "history" : "terminal",
            onClicked: (list, alt) => root.run(list, command, !!alt)
        };
    }

    function query(text: string): var {
        const command = text.slice(GlobalConfig.launcher.commandPrefix.length).trim();
        const lower = command.toLowerCase();
        const past = history.filter(h => h !== command && h.toLowerCase().includes(lower)).map(h => result(h, true));

        if (!command)
            return past.length > 0 ? past : [
                {
                    name: Tr.tr("Run a command"),
                    desc: Tr.tr("Type a shell command, Shift+Enter runs it in a terminal"),
                    icon: "terminal",
                    onClicked: () => {}
                }
            ];
        return [result(command, false), ...past];
    }

    FileView {
        id: storage

        printErrors: false
        path: `${Paths.state}/commands.json`
        onLoaded: {
            try {
                root.history = JSON.parse(text()).filter(h => typeof h === "string");
            } catch (e) {
                root.history = [];
            }
        }
    }
}
