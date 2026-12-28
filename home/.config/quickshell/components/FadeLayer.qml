import QtQuick
import qs.config

// Capa de contenido que entra o sale con un fundido. Sale más rápido de lo que entra,
// y si se arrepiente a medio camino sigue desde donde iba.
Item {
    id: root

    property bool shown: false
    property real alpha: 0
    readonly property bool alive: shown || alpha > 0

    opacity: alpha
    visible: alive
    enabled: shown

    Component.onCompleted: if (shown) fade()
    onShownChanged: fade()
    function fade() {
        anim.stop()
        anim.to = shown ? 1 : 0
        anim.duration = shown ? Config.anim.fadeIn : Config.anim.fadeOut
        anim.easing.type = shown ? Easing.OutCubic : Easing.InQuad
        anim.start()
    }
    NumberAnimation { id: anim; target: root; property: "alpha" }
}
