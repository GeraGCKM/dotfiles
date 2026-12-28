pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Paleta: negro, blanco y transparencias, con un toque del color del wallpaper.
// El acento lo escribe `wall`; sin él (o en modo monochrome) todo es blanco y negro.
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/quickshell/"

    // ---------- modo de color (se recuerda) ----------
    // `wall --color` lo guarda en colores.json y saca los colores, los de la isla y los de foot
    readonly property var modes: Config.wallpapers.colorModes
    property string mode: "tonal-spot"
    readonly property string modeLabel: modes.find(m => m.id === mode)?.label ?? mode

    function nextMode() {
        mode = modes[(modes.findIndex(m => m.id === mode) + 1) % modes.length].id
        if (!setter.running) apply()
    }
    function apply() { setter.requested = mode; setter.running = true }
    // de uno en uno: si cambió mientras corría, al terminar va directo al último
    Process {
        id: setter
        property string requested: ""
        command: [Quickshell.env("HOME") + "/.local/bin/wall", "--color", requested]
        onExited: if (root.mode !== requested) root.apply()
    }

    function readMode(text) {
        if (setter.running) return              // se está cambiando desde aquí
        let m = ""
        try {
            const j = JSON.parse(text)
            m = j.modo ?? (j.dynamic === false ? "monochrome" : "")   // dynamic: formato anterior
        } catch (e) {}
        mode = modes.some(x => x.id === m) ? m : "tonal-spot"
    }
    FileView {
        path: root.stateDir + "colores.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readMode(text())
    }

    // ---------- acento del wallpaper ----------
    property string wallpaperAccent: ""     // "" = no hay
    function readAccent(text) {
        let j = {}
        try { j = JSON.parse(text) ?? {} } catch (e) {}
        const ok = j.modo !== "monochrome" && /^#[0-9a-fA-F]{6}$/.test(j.acento ?? "")
        wallpaperAccent = ok ? j.acento : ""
    }
    FileView {
        path: root.stateDir + "paleta.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readAccent(text())
        onLoadFailed: root.wallpaperAccent = ""
    }

    readonly property bool tinted: mode !== "monochrome" && wallpaperAccent !== ""
    function mix(from, to, t) {
        return Qt.rgba(from.r + (to.r - from.r) * t, from.g + (to.g - from.g) * t, from.b + (to.b - from.b) * t, 1)
    }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    // color real: solo para detalles (workspace activo, volumen, lo seleccionado)
    property color accent: tinted ? wallpaperAccent : "#ffffff"
    property color base: tinted ? mix(Qt.color("#000000"), Qt.color(wallpaperAccent), Config.style.backgroundTint) : "#000000"
    property color foreground: tinted ? mix(Qt.color("#ffffff"), Qt.color(wallpaperAccent), Config.style.foregroundTint) : "#ffffff"
    Behavior on accent { ColorAnimation { duration: Config.anim.colorDuration } }
    Behavior on base { ColorAnimation { duration: Config.anim.colorDuration } }
    Behavior on foreground { ColorAnimation { duration: Config.anim.colorDuration } }

    readonly property color background: alpha(base, Config.style.backgroundOpacity)
    readonly property color foregroundDim: alpha(foreground, 0.6)
    readonly property color foregroundFaint: alpha(foreground, 0.25)

    // superficies dentro de la isla (tarjetas, filas, botones)
    readonly property color surface: alpha(foreground, 0.05)
    readonly property color surfaceHover: alpha(foreground, 0.08)
    readonly property color surfaceActive: alpha(foreground, 0.11)
    readonly property color selection: alpha(accent, tinted ? 0.16 : 0.11)
    readonly property color border: alpha(foreground, 0.16)
}
