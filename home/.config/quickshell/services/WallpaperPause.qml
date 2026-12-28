import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config

// Pausa el fondo animado cuando nadie lo ve (algo en pantalla completa, un juego, sesión bloqueada,
// pantallas apagadas) y lo reanuda cuando ya no queda ningún motivo.
// Las ventanas salen del protocolo de Wayland, así que sirve igual en niri y en Hyprland.
Scope {
    id: root

    property var windows: ToplevelManager.toplevels.values
    readonly property bool covered: windows.some(w => w.fullscreen || isGame(w.appId))
    property bool locked: false      // avisa hypridle (lock_cmd); acaba cuando termina hyprlock
    property bool screensOff: false  // avisa ~/.local/bin/monitors
    readonly property bool animated: {
        const ext = Wallpapers.current.split(".").pop().toLowerCase()
        return Config.wallpapers.sources.some(s => s.id === "animados" && s.types.includes(ext))
    }

    property string applied: ""     // última orden que funcionó: "pause", "resume" o "" (no se sabe)
    property int failures: 0

    function isGame(appId) {
        return Config.wallpapers.pauseApps.some(re => re.test(appId ?? ""))
    }

    onCoveredChanged: check()
    onLockedChanged: checkNow()
    onScreensOffChanged: checkNow()
    onAnimatedChanged: check()
    Component.onCompleted: check()  // al recargar qs, deja el fondo como toque

    IpcHandler {
        target: "wallpaper"
        function lock(): void { root.locked = true; hyprlock.running = true }
        function screensoff(): void { root.screensOff = true }
        function screenson(): void { root.screensOff = false }
    }

    // termina junto con hyprlock, aunque se caiga; corre también al arrancar, por si ya estaba bloqueado
    Process {
        id: hyprlock
        running: true
        command: ["sh", "-c", `
            i=0
            until p=$(pidof hyprlock); do      # el aviso llega un poco antes que hyprlock
                i=$((i + 1)); [ "$i" -lt 25 ] || exit 0
                sleep 0.2
            done
            echo bloqueado
            exec waitpid $p`]
        stdout: SplitParser { onRead: root.locked = true }
        onExited: root.locked = false
    }

    // el teclado o el mouse encienden las pantallas sin pasar por `monitors on`
    IdleMonitor {
        enabled: root.screensOff
        timeout: 1
        respectInhibitors: false
        onIsIdleChanged: if (!isIdle) root.screensOff = false
    }

    // `wall` reanuda el motor para poder cambiar de fondo, y escribe este archivo al terminar
    FileView {
        path: Wallpapers.statePath
        watchChanges: true
        printErrors: false
        onFileChanged: { root.applied = ""; root.check() }
    }

    function check() { failures = 0; delay.restart() }
    function checkNow() { failures = 0; delay.stop(); send() }   // bloquear puede ir seguido de suspender

    // espera a que todo se calme: abrir y cerrar rápido manda una sola orden (o ninguna)
    Timer {
        id: delay
        interval: Config.wallpapers.pauseDelay
        onTriggered: root.send()
    }

    function send() {
        if (runner.running) return             // al terminar se vuelve a revisar
        if (!animated) { applied = ""; return }
        const action = covered || locked || screensOff ? "pause" : "resume"
        if (action === applied) return
        runner.action = action
        runner.running = true
    }

    Process {
        id: runner
        property string action
        command: [Wallpapers.home + "/.local/bin/wall", action === "pause" ? "--pausar" : "--reanudar"]
        onExited: code => {
            root.applied = code === 0 ? action : ""
            if (code !== 0 && ++root.failures >= 3) return   // hasta el próximo cambio
            delay.restart()
        }
    }
}
