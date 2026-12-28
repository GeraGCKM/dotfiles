import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// activo = píldora con el acento; con ventanas = blanco tenue; vacío = apenas visible;
// urgente = parpadea
Row {
    id: root
    spacing: Config.workspaces.spacing

    Repeater {
        id: rep
        // solo ids: los delegados se conservan y cada uno lee su estado actual
        model: ScriptModel { values: Compositor.focusedOutputWorkspaceIds }

        delegate: Rectangle {
            required property var modelData          // id del workspace
            readonly property var ws: Compositor.workspaceById[modelData] ?? null
            readonly property bool urgent: !!ws && ws.urgent
            property real pulse: 1

            anchors.verticalCenter: parent.verticalCenter
            width: widthSpring.value
            height: Config.workspaces.size
            radius: height / 2
            color: !ws ? "transparent"
                 : urgent ? Colors.foreground
                 : ws.active ? Colors.accent
                 : ws.windows > 0 ? Colors.foregroundDim
                 : Colors.foregroundFaint
            opacity: urgent ? pulse : 1

            SequentialAnimation on pulse {
                running: urgent
                loops: Animation.Infinite
                NumberAnimation { to: 0.25; duration: 500; easing.type: Easing.InOutQuad }
                NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutQuad }
            }

            Spring {
                id: widthSpring
                from: 0                              // crece desde 0 al aparecer
                target: !ws ? 0
                      : ws.active ? Config.workspaces.activeWidth
                      : Config.workspaces.size
            }
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }

    // true si el clic cayó sobre un workspace (se ignora la altura: los puntos son chicos)
    function handleClick(x, y) {
        const half = spacing / 2
        for (let i = 0; i < rep.count; i++) {
            const d = rep.itemAt(i)
            if (d && x >= d.x - half && x <= d.x + d.width + half) {
                Compositor.focusWorkspace(d.modelData)
                return true
            }
        }
        return false
    }
}
