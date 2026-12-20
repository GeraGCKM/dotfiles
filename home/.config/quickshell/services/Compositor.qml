pragma Singleton
import QtQuick
import Quickshell

// Capa común. La interfaz solo habla con esto, nunca con un compositor directo.
// Workspace normalizado: { id, idx, name, output, active, focused, urgent, windows }
// Ventana normalizada:   { id, appId, col, row }
Singleton {
    readonly property string name: Hypr.available ? "hyprland" : Niri.available ? "niri" : "unknown"

    // ---------- niri ----------
    readonly property var niriWorkspaces: {
        if (name !== "niri") return []
        const counts = {}
        for (const id in Niri.windows) {
            const ws = Niri.windows[id].workspace_id
            counts[ws] = (counts[ws] ?? 0) + 1
        }
        return Niri.workspaces.map(w => ({
            id: w.id, idx: w.idx, name: w.name ?? "", output: w.output ?? "",
            active: w.is_active, focused: w.is_focused, urgent: w.is_urgent,
            windows: counts[w.id] ?? 0
        }))
    }
    readonly property var niriWindowsByWorkspace: {
        if (name !== "niri") return {}
        const map = {}
        for (const id in Niri.windows) {
            const w = Niri.windows[id]
            if (!map[w.workspace_id]) map[w.workspace_id] = []
            map[w.workspace_id].push({ id: Number(id), appId: w.app_id, col: w.col, row: w.row })
        }
        for (const k in map) map[k].sort((a, b) => a.col - b.col || a.row - b.row)
        return map
    }

    // ---------- común ----------
    readonly property var workspaces: (name === "hyprland" ? Hypr.workspaces
                                     : name === "niri" ? niriWorkspaces : [])
        .slice().sort((a, b) => a.output.localeCompare(b.output) || a.idx - b.idx)

    readonly property var workspaceById: {
        const map = {}
        for (const w of workspaces) map[w.id] = w
        return map
    }

    // workspace id -> ventanas ordenadas como en el layout
    readonly property var windowsByWorkspace: name === "hyprland" ? Hypr.windowsByWorkspace
                                            : name === "niri" ? niriWindowsByWorkspace : ({})

    readonly property var focusedWindowId: name === "hyprland" ? Hypr.focusedWindowId
                                         : name === "niri" ? Niri.focusedWindowId : -1
    readonly property string focusedOutput: name === "hyprland" ? Hypr.focusedOutput
                                          : name === "niri" ? Niri.focusedOutput : ""

    // ids (en orden) de los workspaces del monitor con foco
    readonly property var focusedOutputWorkspaceIds:
        workspaces.filter(w => w.output === focusedOutput).map(w => w.id)

    function focusWorkspace(id) {
        if (name === "hyprland") Hypr.focusWorkspace(id)
        else if (name === "niri") Niri.focusWorkspace(id)
    }
    function focusWindow(id) {
        if (name === "hyprland") Hypr.focusWindow(id)
        else if (name === "niri") Niri.focusWindow(id)
    }
    function quit() {
        if (name === "hyprland") Hypr.quit()
        else if (name === "niri") Niri.quit()
    }
}
