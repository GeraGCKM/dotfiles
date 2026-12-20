import QtQuick
import qs.config
import qs.services
import qs.components

Row {
    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.count > 0 ? "󰂚" : "󰂜"
        color: Notifs.count > 0 ? Colors.foreground : Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size + 2
    }
    AnimatedText {
        anchors.verticalCenter: parent.verticalCenter
        text: String(Notifs.count)
        color: Colors.foreground
    }
}
