import QtQuick
import qs.config
import qs.services

Rectangle {
    id: root
    property var notification
    readonly property var n: notification

    implicitHeight: row.implicitHeight + Config.center.itemPadding * 2
    radius: Config.style.cardRadius
    color: hover.hovered ? Colors.surfaceHover : Colors.surface
    Behavior on color { ColorAnimation { duration: Config.anim.hover } }

    HoverHandler { id: hover }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? Notifs.dismiss(root.n) : Notifs.activate(root.n)
    }

    Row {
        id: row
        x: Config.center.itemPadding
        y: Config.center.itemPadding
        width: parent.width - Config.center.itemPadding * 2
        spacing: 10

        Image {
            id: icon
            width: Config.center.iconSize
            height: width
            source: Notifs.iconFor(root.n)
            sourceSize: Qt.size(width, height)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            visible: source.toString() !== ""
        }

        Column {
            width: row.width - (icon.visible ? icon.width + row.spacing : 0)
            spacing: 2

            Item {
                width: parent.width
                height: app.implicitHeight
                Text {
                    id: app
                    anchors.left: parent.left
                    anchors.right: time.left
                    anchors.rightMargin: 8
                    text: root.n ? root.n.appName : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 3
                }
                Text {
                    id: time
                    anchors.right: parent.right
                    anchors.rightMargin: 18          // espacio para la X
                    text: Notifs.timeOf(root.n)
                    color: Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 3
                }
            }
            Text {
                width: parent.width
                text: root.n ? root.n.summary : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Colors.foreground
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 1
                font.weight: Config.font.weight
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.n ? root.n.body : ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: Config.center.bodyLines
                elide: Text.ElideRight
                color: Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 2
            }
        }
    }

    // X para descartar (visible al pasar el mouse)
    Text {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Config.center.itemPadding - 2
        text: "󰅖"
        color: closeMouse.containsMouse ? Colors.foreground : Colors.foregroundDim
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Config.anim.hover } }
        font.family: Config.font.family
        font.pixelSize: Config.font.size
        MouseArea {
            id: closeMouse
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            onClicked: Notifs.dismiss(root.n)
        }
    }
}
