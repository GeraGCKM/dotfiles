import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services
import qs.components

Row {
    spacing: 8

    ClippingRectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Config.music.compactCover
        height: width
        radius: Math.min(Config.style.cardRadius, width / 2)
        color: Colors.surface
        visible: Media.hasPlayer

        Image {
            anchors.fill: parent
            source: Media.artUrl
            sourceSize: Qt.size(width * 2, height * 2)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: !Media.hasPlayer
        text: "󰝚"
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size + 2
    }

    AnimatedText {
        anchors.verticalCenter: parent.verticalCenter
        text: Media.hasPlayer ? Media.title : "Sin música"
        maxWidth: Config.music.compactTitleWidth
        color: Media.playing ? Colors.foreground : Colors.foregroundDim
    }
}
