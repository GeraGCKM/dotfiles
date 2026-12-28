import QtQuick
import qs.config
import qs.services

Item {
    id: root

    property var info: ({})
    readonly property bool hovered: hover.hovered
    readonly property real targetHeight:
        Math.max(Config.notifs.minHeight,
                 Math.min(Config.notifs.maxHeight, content.implicitHeight + Config.notifs.padding * 2))

    implicitHeight: content.implicitHeight

    HoverHandler { id: hover }

    // clic en la tarjeta: izquierdo = abrir/descartar, derecho = solo descartar
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => m.button === Qt.RightButton ? Notifs.dismissCurrent() : Notifs.activateCurrent()
    }

    Row {
        id: content
        width: parent.width
        spacing: 12

        Image {
            id: icon
            width: Config.notifs.iconSize
            height: width
            source: root.info.icon ?? ""
            sourceSize: Qt.size(width, height)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            visible: source.toString() !== ""
        }

        Column {
            width: content.width - (icon.visible ? icon.width + content.spacing : 0)
            spacing: 2

            Text {
                width: parent.width
                text: (root.info.critical ? "󰀦  " : "") + (root.info.appName ?? "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.info.critical ? Colors.foreground : Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 3
                font.weight: root.info.critical ? Font.Bold : Font.Normal
            }
            Text {
                width: parent.width
                text: root.info.summary ?? ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Colors.foreground
                font.family: Config.font.family
                font.pixelSize: Config.font.size
                font.weight: Config.font.weight
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: root.info.body ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: Config.notifs.bodyLines
                elide: Text.ElideRight
                color: Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 1
            }

            Row {
                spacing: 6
                topPadding: 6
                visible: (root.info.actions ?? []).length > 0

                Repeater {
                    model: root.info.actions ?? []
                    delegate: Rectangle {
                        required property var modelData
                        height: Config.notifs.actionHeight
                        width: label.implicitWidth + 20
                        radius: Math.min(Config.style.cardRadius, height / 2)
                        color: actionMouse.containsMouse ? Colors.surfaceActive : Colors.surface
                        Behavior on color { ColorAnimation { duration: Config.anim.hover } }

                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            textFormat: Text.PlainText
                            color: Colors.foreground
                            font.family: Config.font.family
                            font.pixelSize: Config.font.size - 2
                        }
                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Notifs.invokeAction(parent.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
