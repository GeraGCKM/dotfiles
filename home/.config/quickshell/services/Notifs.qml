pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.config

// Servidor de notificaciones + cola de popups. Quickshell ES el demonio (no mako).
Singleton {
    id: root

    readonly property var list: server.trackedNotifications.values   // historial
    readonly property int count: list.length

    property var current: null          // notificación con popup visible
    property var queue: []              // esperando su turno
    readonly property int queued: queue.length
    readonly property bool currentIsCritical:
        !!current && current.urgency === NotificationUrgency.Critical

    // la isla pausa los popups mientras algo está expandido
    property bool paused: false
    onPausedChanged: if (!paused) showNext()

    // copia de lo que muestra el popup (sobrevive a la animación de cierre)
    property var shown: ({})

    // hora de llegada por id (las notificaciones no la traen)
    property var times: ({})

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: false
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true
            root.times[n.id] = new Date()
            n.closed.connect(() => root.forget(n))
            if (n.lastGeneration) return          // re-emitida tras recargar: sin popup
            root.queue = root.queue.concat([n])
            root.showNext()
        }
    }

    function iconFor(n) {
        if (!n) return ""
        if (n.image) return n.image
        const ic = n.appIcon
        if (!ic) return ""
        if (ic.startsWith("/")) return "file://" + ic
        if (ic.includes("://")) return ic
        return Quickshell.iconPath(ic, true)
    }

    function timeOf(n) {
        const t = n ? times[n.id] : null
        return t ? Qt.formatTime(t, Config.clock.timeFormat) : ""
    }

    function snapshot(n) {
        const actions = []
        for (let i = 0; i < n.actions.length; i++) {
            const a = n.actions[i]
            if (a.identifier !== "default") actions.push({ id: a.identifier, text: a.text })
        }
        return {
            appName: n.appName,
            summary: n.summary,
            body: n.body,
            icon: iconFor(n),
            critical: n.urgency === NotificationUrgency.Critical,
            actions: actions
        }
    }

    // ---------- popups ----------
    function showNext() {
        if (paused || current || queue.length === 0) return
        const n = queue[0]
        queue = queue.slice(1)
        shown = snapshot(n)
        current = n
    }

    function advance() {
        current = null
        if (queue.length > 0) Qt.callLater(showNext)
    }

    function clearQueue() { queue = [] }

    // la notificación se cerró (por nosotros o por la app)
    function forget(n) {
        delete times[n.id]
        if (queue.includes(n)) queue = queue.filter(x => x !== n)
        if (current === n) advance()
    }

    // se acabó el tiempo del popup: queda en el historial (salvo transient)
    function finishCurrent() {
        if (!current) return
        const n = current
        advance()
        if (n.transient) n.expire()
    }

    // ---------- acciones (popup y centro) ----------
    function findAction(n, identifier) {
        for (let i = 0; i < n.actions.length; i++)
            if (n.actions[i].identifier === identifier) return n.actions[i]
        return null
    }

    function invoke(n, identifier) {
        if (!n) return
        const a = findAction(n, identifier)
        if (!a) return
        a.invoke()                        // si no es "resident", la app la da por cerrada
        if (n.resident && n === current) finishCurrent()
    }

    // clic: acción por defecto si existe; si no, descartar
    function activate(n) {
        if (!n) return
        if (findAction(n, "default")) invoke(n, "default")
        else n.dismiss()
    }

    function dismiss(n) { if (n) n.dismiss() }

    function clearAll() {
        for (const n of Array.from(list)) n.dismiss()
    }

    // atajos para el popup
    function invokeAction(identifier) { invoke(current, identifier) }
    function activateCurrent() { activate(current) }
    function dismissCurrent() { dismiss(current) }
}
