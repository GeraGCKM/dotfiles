pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Apps instaladas (.desktop): íconos, búsqueda fuzzy, conteo de uso y lanzar.
Singleton {
    id: root

    readonly property var all: Array.from(DesktopEntries.applications.values)
    // DesktopEntries carga en segundo plano: esto fuerza recalcular cuando termina
    readonly property int revision: all.length

    // ---------- íconos (overview) ----------
    function entryFor(appId) {
        revision
        return appId ? DesktopEntries.heuristicLookup(appId) : null
    }
    function iconFor(appId) {
        const e = entryFor(appId)
        const name = (e && e.icon) ? e.icon : (appId || "")
        return Quickshell.iconPath(name, "application-x-executable")
    }
    function iconOf(entry) {
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : "", "application-x-executable")
    }

    // ---------- uso (cuántas veces se abrió cada app) ----------
    FileView {
        id: usageFile
        path: Quickshell.env("HOME") + "/.local/state/quickshell/launcher-usage.json"
        onLoadFailed: err => { if (err === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: usage
            property var counts: ({})
        }
    }

    // ---------- búsqueda ----------
    // 0 = no coincide; más alto = mejor
    function fuzzy(q, text) {
        if (!text) return 0
        const t = text.toLowerCase()
        const idx = t.indexOf(q)
        if (idx === 0) return 10                                   // empieza igual
        if (idx > 0) return /[\s\-_.]/.test(t[idx - 1]) ? 8 : 6    // inicio de palabra / en medio
        // subsecuencia: letras en orden, premiando seguidas e inicios de palabra
        let ti = 0, score = 0, streak = 0
        for (const c of q) {
            const found = t.indexOf(c, ti)
            if (found < 0) return 0
            streak = found === ti ? streak + 1 : 0
            score += 1 + streak
            if (found === 0 || /[\s\-_.]/.test(t[found - 1])) score += 2
            ti = found + 1
        }
        return Math.min(5, score / q.length)
    }

    function search(query, limit) {
        const q = query.trim().toLowerCase()
        const counts = usage.counts
        const scored = []
        for (const e of all) {
            let s = 0
            if (q !== "") {
                s = Math.max(fuzzy(q, e.name) * 3, fuzzy(q, e.genericName) * 1.5)
                for (let i = 0; i < e.keywords.length; i++) s = Math.max(s, fuzzy(q, e.keywords[i]))
                if (s <= 0) continue
            }
            s += Math.log(1 + (counts[e.id] ?? 0)) * 2    // lo que más usas, más arriba
            scored.push({ e: e, s: s })
        }
        scored.sort((a, b) => b.s - a.s || a.e.name.localeCompare(b.e.name))
        return scored.slice(0, limit).map(x => x.e)
    }

    // ---------- lanzar ----------
    // Cada app (o archivo) va en su propio scope de systemd (como el spawn de niri): así cerrar
    // o reiniciar la isla nunca cierra lo que abriste desde aquí.
    function launch(e) {
        if (!e) return
        const c = Object.assign({}, usage.counts)
        c[e.id] = (c[e.id] ?? 0) + 1
        usage.counts = c
        usageFile.writeAdapter()

        const cmd = Array.from(e.command)
        if (cmd.length === 0) { e.execute(); return }
        const full = e.runInTerminal ? ["footclient", "-e"].concat(cmd) : cmd
        runDetached(full, e.workingDirectory)
    }
    function runDetached(cmd, dir) {
        Quickshell.execDetached({
            command: ["systemd-run", "--user", "--scope", "--quiet", "--collect",
                      "--slice=app.slice", "--"].concat(cmd),
            workingDirectory: dir
        })
    }
}
