pragma Singleton
import QtQuick
import Quickshell

// Acciones de sesión. QS solo las dispara; las hacen las herramientas del sistema.
// Bloquear pasa por logind → hypridle (lock_cmd) → hyprlock, igual que el atajo y el temporizador.
Singleton {
    function lock()     { Quickshell.execDetached(["loginctl", "lock-session"]) }
    function logout()   { Compositor.quit() }
    function suspend()  { Quickshell.execDetached(["systemctl", "suspend"]) }
    function reboot()   { Quickshell.execDetached(["systemctl", "reboot"]) }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]) }

    function run(id) {
        if (id === "lock") lock()
        else if (id === "logout") logout()
        else if (id === "suspend") suspend()
        else if (id === "reboot") reboot()
        else if (id === "poweroff") poweroff()
        else console.warn("session: acción desconocida:", id)
    }
}
