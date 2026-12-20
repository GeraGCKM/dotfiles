import QtQuick
import Quickshell
import qs.config
import qs.services

Row {
    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "󰐥"
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size + 2
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Quickshell.env("USER") ?? ""
        color: Colors.foreground
        font.family: Config.font.family
        font.pixelSize: Config.font.size
        font.weight: Config.font.weight
    }
}
