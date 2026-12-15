pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.utils

// Todo list and scratch notes for the dashboard planner
Singleton {
    id: root

    // [{ id, text, done, created }]
    property list<var> todos: []
    property string notes

    readonly property int remaining: todos.filter(t => !t.done).length

    function addTodo(text: string): void {
        text = text.trim();
        if (!text)
            return;
        const now = Date.now();
        todos = [...todos,
            {
                id: `${now}`,
                text,
                done: false,
                created: now
            }
        ];
        save();
    }

    function toggleTodo(id: string): void {
        todos = todos.map(t => t.id === id ? Object.assign({}, t, {
                done: !t.done
            }) : t);
        save();
    }

    function editTodo(id: string, text: string): void {
        text = text.trim();
        if (!text) {
            removeTodo(id);
            return;
        }
        todos = todos.map(t => t.id === id ? Object.assign({}, t, {
                text
            }) : t);
        save();
    }

    function removeTodo(id: string): void {
        todos = todos.filter(t => t.id !== id);
        save();
    }

    function moveTodo(from: int, to: int): void {
        if (from === to || from < 0 || to < 0 || from >= todos.length || to >= todos.length)
            return;
        const list = [...todos];
        const [item] = list.splice(from, 1);
        list.splice(to, 0, item);
        todos = list;
        save();
    }

    function clearDone(): void {
        todos = todos.filter(t => !t.done);
        save();
    }

    function setNotes(text: string): void {
        notes = text;
        notesSave.restart();
    }

    function save(): void {
        storage.setText(JSON.stringify({
            todos: root.todos,
            notes: root.notes
        }));
    }

    // Notes save once typing pauses rather than on every key
    Timer {
        id: notesSave

        interval: 600
        onTriggered: root.save()
    }

    FileView {
        id: storage

        // Loading synchronously means the file is read before anything can save over it
        blockLoading: true
        printErrors: false
        path: `${Paths.state}/planner.json`
        onLoaded: {
            try {
                const json = JSON.parse(text());
                root.todos = (json.todos ?? []).filter(t => t && typeof t.text === "string");
                root.notes = json.notes ?? "";
            } catch (e) {}
        }
    }
}
