import QtQuick
import qs.config
import qs.services

Item {
    id: root
    implicitHeight: Config.island.height

    readonly property real level: Math.min(1, Audio.volume)
    readonly property string iconText:
        Audio.muted || Audio.volume <= 0 ? "󰝟"
        : Audio.volume < 0.34 ? "󰕿"
        : Audio.volume < 0.67 ? "󰖀"
        : "󰕾"
    readonly property color barColor: Audio.muted ? Colors.foregroundFaint : Colors.foreground

    Text {
        id: icon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Config.font.size + 6                 // fijo: no mueve la barra al cambiar de ícono
        text: root.iconText
        color: Audio.muted ? Colors.foregroundDim : Colors.foreground
        font.family: Config.font.family
        font.pixelSize: Config.font.size + 2
    }

    TextMetrics {
        id: pctMetrics
        font: pct.font
        text: "100"
    }

    Text {
        id: pct
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: pctMetrics.width                     // fijo: ancho de "100"
        horizontalAlignment: Text.AlignRight
        text: Math.round(Audio.volume * 100)
        color: Colors.foreground
        font.family: Config.font.family
        font.pixelSize: Config.font.size
        font.weight: Config.font.weight
    }

    Rectangle {
        id: track
        anchors.left: icon.right
        anchors.right: pct.left
        anchors.leftMargin: 8
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: Config.osd.barHeight
        radius: Math.min(Config.island.radius, height / 2)
        color: Colors.border

        Rectangle {
            height: parent.height
            radius: parent.radius
            width: parent.width * root.level
            color: root.barColor
            Behavior on width { NumberAnimation { duration: Config.osd.barDuration; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
