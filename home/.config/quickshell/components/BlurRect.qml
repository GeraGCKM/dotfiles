import QtQuick

// Dónde va el blur de una caja que se mueve. Quickshell manda la región al instante, pero el dibujo
// puede llegar a la pantalla un cuadro después: el blur se adelantaba y asomaba por la orilla.
// Por eso cubre solo lo que la caja ocupa en este cuadro Y en el anterior: nunca se sale de ella.
// En reposo no hace nada.
Item {
    id: root

    required property Item box
    readonly property rect now: Qt.rect(Math.round(box.x), Math.round(box.y), Math.round(box.width), Math.round(box.height))
    property rect last
    property rect value

    function same(a, b) { return a.x === b.x && a.y === b.y && a.width === b.width && a.height === b.height }
    function common(a, b) {
        const x = Math.max(a.x, b.x), y = Math.max(a.y, b.y)
        return Qt.rect(x, y, Math.max(0, Math.min(a.x + a.width, b.x + b.width) - x),
                             Math.max(0, Math.min(a.y + a.height, b.y + b.height) - y))
    }

    onNowChanged: if (!follow.running) follow.start()
    Component.onCompleted: { last = now; value = now }

    FrameAnimation {
        id: follow
        onTriggered: {
            root.value = root.common(root.last, root.now)
            root.last = root.now
            if (root.same(root.value, root.now)) stop()
        }
    }
}
