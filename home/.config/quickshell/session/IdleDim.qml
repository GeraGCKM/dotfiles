import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Capa negra sobre todas las pantallas. Solo dibuja; el estado vive en services/Dim.
Scope {
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: win
            required property var modelData

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-idle-dim"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region {}                      // no atrapa clics

            property real level: 0
            visible: Dim.target > 0 || level > 0.001

            NumberAnimation {
                id: anim
                target: win
                property: "level"
                easing.type: Easing.OutCubic
            }
            // cada cambio de destino anima con su propia duración (entrar lento, salir rápido, negro)
            Connections {
                target: Dim
                function onTargetChanged() {
                    anim.stop()
                    anim.to = Dim.target
                    anim.duration = Dim.duration
                    anim.start()
                }
            }

            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: win.level
            }
        }
    }
}
