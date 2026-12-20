pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Backend de Hyprland (módulo Quickshell.Hyprland). Solo lo usa Compositor.
// Entrega los mismos objetos normalizados que el backend de niri.
// (No se llama Hyprland.qml para no chocar con el tipo Hyprland de Quickshell.)
Singleton {
    id: root

    // XDG_CURRENT_DESKTOP lo pone SDDM en cada login: no queda viejo como las variables de systemd
    readonly property bool available: (Quickshell.env("XDG_CURRENT_DESKTOP") ?? "").includes("Hyprland")
        && (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "") !== ""

    // workspace normalizado: { id, idx, name, output, active, focused, urgent, windows }
    readonly property var workspaces: {
        if (!available) return []
        return Array.from(Hyprland.workspaces.values)
            .filter(w => w.id > 0)                       // sin especiales ni con nombre
            .map(w => ({
                id: w.id, idx: w.id, name: "",
                output: w.monitor ? w.monitor.name : "",
                active: w.active, focused: w.focused, urgent: w.urgent,
                windows: Array.from(w.toplevels.values).length
            }))
    }

    // workspace id -> ventanas { id, appId, col, row }, ordenadas por posición
    readonly property var windowsByWorkspace: {
        if (!available) return {}
        const map = {}
        for (const w of Array.from(Hyprland.workspaces.values)) {
            if (w.id <= 0) continue
            map[w.id] = Array.from(w.toplevels.values).map(t => {
                const at = t.lastIpcObject && t.lastIpcObject.at ? t.lastIpcObject.at : [0, 0]
                return {
                    id: root.normAddr(t.address),
                    appId: t.wayland ? (t.wayland.appId ?? "") : "",
                    col: at[0], row: at[1]
                }
            }).sort((a, b) => a.col - b.col || a.row - b.row)
        }
        return map
    }

    readonly property string focusedWindowId: {
        if (!available) return ""
        const t = Array.from(Hyprland.toplevels.values).find(t => t.activated)
        return t ? normAddr(t.address) : ""
    }

    readonly property string focusedOutput: available && Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""

    // las posiciones (lastIpcObject) no se actualizan solas: refrescar cuando se mueven ventanas
    Connections {
        target: root.available ? Hyprland : null
        function onRawEvent(e) {
            if (["openwindow", "closewindow", "movewindow", "movewindowv2"].includes(e.name))
                Hyprland.refreshToplevels()
        }
    }

    function normAddr(a) {
        const s = String(a ?? "")
        return s === "" || s.startsWith("0x") ? s : "0x" + s
    }

    // en modo Lua, hyprctl/dispatch reciben código Lua (hl.dsp.*)
    function dispatch(lua, legacy) { Hyprland.dispatch(Hyprland.usingLua ? lua : legacy) }

    function focusWorkspace(id) { dispatch(`hl.dsp.focus({ workspace = ${id} })`, `workspace ${id}`) }
    function focusWindow(addr) { dispatch(`hl.dsp.focus({ window = "address:${addr}" })`, `focuswindow address:${addr}`) }
    function quit() { dispatch("hl.dsp.exit()", "exit") }
}
