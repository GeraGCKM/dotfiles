import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services

Item {
    id: root
    readonly property var p: Media.active
    readonly property real ratio: p && p.length > 0 ? Math.min(1, p.position / p.length) : 0

    implicitWidth: Config.music.width - Config.center.padding * 2
    implicitHeight: Media.hasPlayer ? Config.music.coverSize : empty.implicitHeight

    // position no se actualiza sola: refrescar cada segundo mientras suena
    Timer {
        interval: 1000
        repeat: true
        running: root.p ? root.p.isPlaying : false
        onTriggered: root.p.positionChanged()
    }

    Text {
        id: empty
        anchors.centerIn: parent
        visible: !Media.hasPlayer
        text: "Nada reproduciéndose"
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 1
    }

    Row {
        visible: Media.hasPlayer
        width: parent.width
        spacing: 14

        // ---------- portada ----------
        ClippingRectangle {
            width: Config.music.coverSize
            height: width
            radius: Config.style.cardRadius
            color: Colors.surface

            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "󰝚"
                color: Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: 32
            }
            Image {
                id: art
                anchors.fill: parent
                source: Media.artUrl
                sourceSize: Qt.size(width * 2, height * 2)
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
            }
        }

        // ---------- info + controles ----------
        Item {
            width: parent.width - Config.music.coverSize - parent.spacing
            height: Config.music.coverSize

            Column {
                width: parent.width
                spacing: 2

                Text {
                    width: parent.width
                    text: Media.title
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Colors.foreground
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size + 1
                    font.weight: Config.font.weight
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: Media.artist
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 1
                }
                Text {
                    text: Media.identity + (Media.players.length > 1 ? "  󰒭" : "")
                    color: identityMouse.containsMouse && Media.players.length > 1 ? Colors.foreground : Colors.foregroundFaint
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 3
                    MouseArea {
                        id: identityMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: Media.players.length > 1
                        onClicked: Media.cycle()
                    }
                }
            }

            Column {
                anchors.bottom: parent.bottom
                width: parent.width
                spacing: 6

                // barra de progreso (clic para adelantar/regresar)
                Item {
                    width: parent.width
                    height: 12

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 4
                        radius: Math.min(Config.style.cardRadius, height / 2)
                        color: Colors.border

                        Rectangle {
                            height: parent.height
                            radius: parent.radius
                            width: parent.width * root.ratio
                            color: Colors.foreground
                            Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: Media.canSeek
                        cursorShape: Media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: m => Media.seekTo(m.x / width)
                    }
                }

                // tiempos + botones
                Item {
                    width: parent.width
                    height: controls.implicitHeight

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.p ? Media.formatTime(root.p.position) + " / " + Media.formatTime(root.p.length) : ""
                        color: Colors.foregroundDim
                        font.family: Config.font.family
                        font.pixelSize: Config.font.size - 3
                    }

                    Row {
                        id: controls
                        anchors.right: parent.right
                        spacing: 14

                        Repeater {
                            // ok = el reproductor lo permite (si no, se ve tenue y no hace nada)
                            model: [
                                { icon: "󰒮", ok: !!root.p && root.p.canGoPrevious, action: () => Media.previous() },
                                { icon: Media.playing ? "󰏤" : "󰐊", ok: !!root.p && root.p.canTogglePlaying, action: () => Media.togglePlaying() },
                                { icon: "󰒭", ok: !!root.p && root.p.canGoNext, action: () => Media.next() }
                            ]
                            delegate: Text {
                                required property var modelData
                                text: modelData.icon
                                color: modelData.ok ? Colors.foreground : Colors.foregroundFaint
                                font.family: Config.font.family
                                font.pixelSize: Config.font.size + 6
                                // crece con el mouse encima, se achica al presionar
                                scale: !modelData.ok ? 1 : btn.pressed ? 0.88 : btn.containsMouse ? 1.15 : 1
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                                MouseArea {
                                    id: btn
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    enabled: parent.modelData.ok
                                    onClicked: parent.modelData.action()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
