import QtQuick

// Resorte para un número: al cambiar `target` a medio camino sigue desde donde va y con la
// velocidad que lleva. Usa la solución exacta, así que no depende de los FPS.
QtObject {
    id: root

    property real target: 0
    property real value: 0
    property real velocity: 0
    property real speed: 28          // más alto = más rápido
    property real damping: 0.9       // 1 = sin rebote
    property real precision: 0.5     // a esta distancia se da por terminado
    readonly property bool running: frames.running

    onTargetChanged: if (Math.abs(target - value) > 0) frames.start()

    // ir directo, sin animar: a donde ya iba, o a `v` (cambia `target`: no usar si tiene un binding)
    function snap() {
        frames.stop()
        velocity = 0
        value = target
    }
    function jump(v) { target = v; snap() }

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
            value = target
            frames.stop()
        } else {
            value = target + next
        }
    }

    readonly property FrameAnimation clock: FrameAnimation {
        id: frames
        onTriggered: root.step(frameTime)
    }
}
