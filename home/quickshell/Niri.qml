pragma Singleton
// Quickshell has no niri module, so follow `niri msg event-stream`.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var workspaces: []
    property var windows: ({})
    property var focusedId: null
    readonly property string title: windows[focusedId]?.title ?? ""

    function action(...args) {
        Quickshell.execDetached(["niri", "msg", "action", ...args]);
    }

    function handle(event) {
        if (event.WorkspacesChanged) {
            workspaces = event.WorkspacesChanged.workspaces.sort((a, b) => a.idx - b.idx);
        } else if (event.WorkspaceActivated) {
            const { id, focused } = event.WorkspaceActivated;
            const output = workspaces.find(w => w.id === id)?.output;
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === output ? w.id === id : w.is_active,
                is_focused: focused ? w.id === id : w.is_focused
            }));
        } else if (event.WorkspaceUrgencyChanged) {
            const { id, urgent } = event.WorkspaceUrgencyChanged;
            workspaces = workspaces.map(w => w.id === id ? Object.assign({}, w, { is_urgent: urgent }) : w);
        } else if (event.WorkspaceActiveWindowChanged) {
            const { workspace_id, active_window_id } = event.WorkspaceActiveWindowChanged;
            workspaces = workspaces.map(w => w.id === workspace_id ? Object.assign({}, w, { active_window_id }) : w);
        } else if (event.WindowsChanged) {
            const next = {};
            for (const w of event.WindowsChanged.windows) {
                next[w.id] = w;
                if (w.is_focused)
                    focusedId = w.id;
            }
            windows = next;
        } else if (event.WindowOpenedOrChanged) {
            const w = event.WindowOpenedOrChanged.window;
            windows = Object.assign({}, windows, { [w.id]: w });
            if (w.is_focused)
                focusedId = w.id;
        } else if (event.WindowClosed) {
            const next = Object.assign({}, windows);
            delete next[event.WindowClosed.id];
            windows = next;
        } else if (event.WindowFocusChanged) {
            focusedId = event.WindowFocusChanged.id;
        }
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => root.handle(JSON.parse(line))
        }
        onExited: retry.start()
    }

    Timer {
        id: retry
        interval: 1000
        onTriggered: stream.running = true
    }
}
