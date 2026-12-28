pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Paleta: negro, blanco y transparencias, con un toque del color del wallpaper.
// El acento lo escribe `wall`; sin él (o con el interruptor apagado) todo es blanco y negro.
Singleton {
    id: root

    readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/quickshell/"

    // ---------- interruptor (se recuerda) ----------
    readonly property bool dynamic: prefs.dynamic
    function toggleDynamic() {
        prefs.dynamic = !prefs.dynamic
        prefsFile.writeAdapter()
    }
    FileView {
        id: prefsFile
        path: root.stateDir + "colores.json"
        printErrors: false
        JsonAdapter {
            id: prefs
            property bool dynamic: true
        }
    }

    // ---------- acento del wallpaper ----------
    property string wallpaperAccent: ""     // "" = no hay
    function readAccent(text) {
        let hex = ""
        try { hex = String(JSON.parse(text).acento) } catch (e) {}
        wallpaperAccent = /^#[0-9a-fA-F]{6}$/.test(hex) ? hex : ""
    }
    FileView {
        path: root.stateDir + "paleta.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.readAccent(text())
        onLoadFailed: root.wallpaperAccent = ""
    }

    readonly property bool tinted: dynamic && wallpaperAccent !== ""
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
