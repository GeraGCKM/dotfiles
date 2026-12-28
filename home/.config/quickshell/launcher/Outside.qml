import QtQuick
import QtQuick.Effects
import qs.config

// Una tira de lo que rodea a la caja: pantalla oscurecida y la parte de la sombra que le toca.
Item {
    id: strip
    required property Item box
    required property real shown

    clip: true
    opacity: shown
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, Config.launcher.dim)
    }
    RectangularShadow {
        x: strip.box.x - strip.x
        y: strip.box.y - strip.y
        width: strip.box.width
        height: strip.box.height
        offset.y: Config.launcher.shadowOffset
        blur: Config.launcher.shadowBlur
        radius: Config.launcher.radius
        color: Qt.rgba(0, 0, 0, Config.launcher.shadowOpacity)
    }
}
