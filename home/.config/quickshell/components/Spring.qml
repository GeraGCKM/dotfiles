import QtQuick
import qs.config

// Un número que sigue a `target` con un resorte. Si el destino cambia a medio camino conserva
// la velocidad. Avanza en cada cuadro del monitor (SpringAnimation de Qt va en pasos fijos de
// 16 ms: a 165 Hz se ve entrecortada). En reposo no hace nada.
QtObject {
    id: root

    property real target: 0
    property real from: NaN          // si se da, arranca ahí y va hacia el destino
    property bool follow: false      // true: va pegado al destino, sin animar
    property real value: 0
    property real velocity: 0
    property real speed: Config.anim.springSpeed        // más alto = más rápido
    property real damping: Config.anim.springDamping    // 1 = sin rebote
    property real precision: 0.05    // a esta distancia se da por terminado
    property bool ready: false
    readonly property bool running: frames.running

    Component.onCompleted: {
        ready = true
        if (isNaN(from)) snap()
        else { value = from; frames.start() }
    }
    onTargetChanged: if (ready) { if (follow) snap(); else if (target !== value) frames.start() }
    onFollowChanged: if (follow) snap()

    // ir directo, sin animar: a donde ya iba, o a `v` (cambia `target`: no usar si tiene un binding)
    function snap() { frames.stop(); velocity = 0; value = target }
    function jump(v) { target = v; snap() }

    // solución exacta del resorte amortiguado: da lo mismo a 60 que a 165 Hz
    function step(dt) {
        if (dt <= 0) return
        const z = Math.min(damping, 0.999)      // con 1 exacto se dividiría entre cero
        const a = z * speed
        const w = speed * Math.sqrt(1 - z * z)
        const d = value - target
        const b = (velocity + a * d) / w
        const e = Math.exp(-a * dt), c = Math.cos(w * dt), s = Math.sin(w * dt)
        const next = e * (d * c + b * s)
        velocity = e * ((b * w - a * d) * c - (d * w + a * b) * s)
        if (Math.abs(next) < precision && Math.abs(velocity) < precision * speed) {
            velocity = 0
            value = target                      // antes de parar: quien mire `running` recibe el valor final
            frames.stop()
        } else {
            value = target + next
        }
    }

    readonly property FrameAnimation clock: FrameAnimation {
        id: frames
        onTriggered: root.step(Math.min(frameTime, 0.033))   // un cuadro tardado no da un brinco
    }
}
