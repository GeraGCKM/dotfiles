import QtQuick
import qs.config

// Un número que sigue a `target` con un resorte. Si el destino cambia a medio camino conserva
// la velocidad. Avanza en cada cuadro del monitor (SpringAnimation de Qt va en pasos fijos de
// 16 ms: a 165 Hz se ve entrecortada). En reposo no hace nada.
Item {
    id: root

    property real target: 0
    property bool follow: false     // true: va pegado al destino, sin animar
    property real value: 0
    property real velocity: 0
    property real from: NaN         // si se da, arranca ahí y va hacia el destino
    property bool ready: false

    readonly property real omega: 2 * Math.PI / (Config.anim.springDuration / 1000)
    readonly property real zeta: 1 - Config.anim.springBounce

    Component.onCompleted: {
        ready = true
        if (isNaN(from)) snap()
        else { value = from; tick.start() }
    }
    onTargetChanged: if (ready) { if (follow) snap(); else tick.start() }
    onFollowChanged: if (follow) snap()

    function snap() { tick.stop(); velocity = 0; value = target }

    // solución exacta del resorte amortiguado: da lo mismo a 60 que a 165 Hz
    function step(dt) {
        const x = value - target, v = velocity
        const wd = omega * Math.sqrt(1 - zeta * zeta)
        const e = Math.exp(-zeta * omega * dt), c = Math.cos(wd * dt), s = Math.sin(wd * dt)
        const nx = e * (x * c + (v + zeta * omega * x) / wd * s)
        velocity = e * (v * c - (zeta * omega * v + omega * omega * x) / wd * s)
        if (Math.abs(nx) < 0.05 && Math.abs(velocity) < 5) snap()
        else value = target + nx
    }

    FrameAnimation {
        id: tick
        onTriggered: root.step(Math.min(frameTime, 0.033))   // un cuadro tardado no da un brinco
    }
}
