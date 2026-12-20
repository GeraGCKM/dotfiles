pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backend de niri: estado por el event stream del socket IPC. Solo lo usa Compositor.
Singleton {
    id: root

    readonly property string socketPath: Quickshell.env("NIRI_SOCKET") ?? ""
    // NIRI_SOCKET puede quedar viejo en el entorno de systemd: en una sesión de Hyprland no usarlo
    readonly property bool available: socketPath !== ""
        && (Quickshell.env("XDG_CURRENT_DESKTOP") ?? "").includes("niri")

    property var workspaces: []      // objetos crudos de niri
    property var windows: ({})       // id -> { app_id, workspace_id, col, row }
    property var focusedWindowId: -1

    readonly property string focusedOutput: {
        const ws = workspaces.find(w => w.is_focused)
        return ws ? (ws.output ?? "") : ""
    }

    function focusWorkspace(id) { send({ Action: { FocusWorkspace: { reference: { Id: id } } } }) }
    function focusWindow(id) { send({ Action: { FocusWindow: { id: id } } }) }
    function quit() { send({ Action: { Quit: { skip_confirmation: true } } }) }

    // ---------- event stream ----------
    Socket {
        id: stream
        path: root.socketPath
        connected: root.available
        onConnectedChanged: if (connected) { write('"EventStream"\n'); flush() }
        onError: e => console.warn("niri: error en event stream:", e)
        parser: SplitParser { onRead: line => root.handleEvent(line) }
    }

    function slim(w) {
        const pos = w.layout && w.layout.pos_in_scrolling_layout ? w.layout.pos_in_scrolling_layout : null
        return { app_id: w.app_id ?? "", workspace_id: w.workspace_id, col: pos ? pos[0] : 0, row: pos ? pos[1] : 0 }
    }
    function same(a, b) {
        return a && b && a.app_id === b.app_id && a.workspace_id === b.workspace_id && a.col === b.col && a.row === b.row
    }

    function handleEvent(line) {
        let ev
        try { ev = JSON.parse(line) } catch (e) { return }

        if (ev.WorkspacesChanged) {
            workspaces = ev.WorkspacesChanged.workspaces
        } else if (ev.WorkspaceActivated) {
            const { id, focused } = ev.WorkspaceActivated
            const target = workspaces.find(w => w.id === id)
            if (!target) return
            workspaces = workspaces.map(w => {
                const c = Object.assign({}, w)
                if (w.output === target.output) c.is_active = (w.id === id)
                if (focused) c.is_focused = (w.id === id)
                return c
            })
        } else if (ev.WorkspaceUrgencyChanged) {
            const { id, urgent } = ev.WorkspaceUrgencyChanged
            workspaces = workspaces.map(w => w.id === id ? Object.assign({}, w, { is_urgent: urgent }) : w)
        } else if (ev.WindowsChanged) {
            const map = {}
            let focused = -1
            for (const w of ev.WindowsChanged.windows) {
                map[w.id] = slim(w)
                if (w.is_focused) focused = w.id
            }
            windows = map
            focusedWindowId = focused
        } else if (ev.WindowOpenedOrChanged) {
            const w = ev.WindowOpenedOrChanged.window
            if (w.is_focused) focusedWindowId = w.id
            const s = slim(w)
            if (same(windows[w.id], s)) return          // solo cambió el título: nada que hacer
            const map = Object.assign({}, windows)
            map[w.id] = s
            windows = map
        } else if (ev.WindowClosed) {
            const map = Object.assign({}, windows)
            delete map[ev.WindowClosed.id]
            windows = map
        } else if (ev.WindowFocusChanged) {
            focusedWindowId = ev.WindowFocusChanged.id ?? -1
        } else if (ev.WindowLayoutsChanged) {
            // cambian tamaños a menudo; solo nos importa la posición (columna/fila)
            let map = null
            for (const [id, layout] of ev.WindowLayoutsChanged.changes) {
                const old = windows[id]
                const pos = layout.pos_in_scrolling_layout
                if (!old || !pos || (old.col === pos[0] && old.row === pos[1])) continue
                if (!map) map = Object.assign({}, windows)
                map[id] = Object.assign({}, old, { col: pos[0], row: pos[1] })
            }
            if (map) windows = map
        }
        // eventos desconocidos o que no usamos: se ignoran
    }

    // ---------- acciones (conexión aparte, una por petición) ----------
    property var pending: []

    function send(obj) {
        pending.push(JSON.stringify(obj))
        if (!actions.connected) actions.connected = true
    }

    Socket {
        id: actions
        path: root.socketPath
        onConnectedChanged: {
            if (connected && root.pending.length > 0) { write(root.pending.shift() + "\n"); flush() }
        }
        parser: SplitParser {
            onRead: reply => {
                if (!reply.includes('"Ok"')) console.warn("niri:", reply)
                actions.connected = false
                if (root.pending.length > 0) Qt.callLater(() => actions.connected = true)
            }
        }
    }
}
