pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Estado de la capa que atenúa la pantalla antes de bloquear (la dibuja session/IdleDim).
// La dispara hypridle por IPC: qs ipc call idle dim | undim
Singleton {
    id: root
    property bool dimmed: false

    readonly property real target: dimmed ? Config.idle.dimOpacity : 0
    readonly property int duration: dimmed ? Config.idle.dimIn : Config.idle.dimOut

    IpcHandler {
        target: "idle"
        function dim(): void { root.dimmed = true }
        function undim(): void { root.dimmed = false }
    }
}
