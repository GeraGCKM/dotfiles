import QtQuick
import qs.config
import qs.services
import qs.components

Row {
    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰋩"
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size + 2
    }
    AnimatedText {
        anchors.verticalCenter: parent.verticalCenter
        text: Wallpapers.currentName
        maxWidth: 160
        color: Colors.foreground
    }
}
