import QtQuick
import Quickshell
import Quickshell.Wayland

// Ventana transparente de pantalla completa, solo mientras algo está expandido.
// Atrapa clics fuera de la isla para cerrarla; deja un hueco exacto sobre la cápsula.
PanelWindow {
    id: root
    required property var island

    screen: island.screen
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "qs-island-catcher"

    visible: island.expanded

    mask: Region {
        x: 0
        y: 0
        width: root.width
        height: root.height

        Region {
            intersection: Intersection.Subtract
            x: root.island.capsuleRect.x
            y: root.island.capsuleRect.y
            width: root.island.capsuleRect.width
            height: root.island.capsuleRect.height
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: root.island.collapse()
    }
}
