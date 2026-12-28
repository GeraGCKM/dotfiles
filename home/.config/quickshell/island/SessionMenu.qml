import QtQuick
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    signal done()   // la isla se cierra al recibirlo

    // confirm: pide una segunda activación (las que cierran lo que tengas abierto)
    readonly property var actions: [
        { id: "lock",     icon: "󰌾", label: "Bloquear",  confirm: false },
        { id: "logout",   icon: "󰍃", label: "Salir",     confirm: true  },
        { id: "suspend",  icon: "󰤄", label: "Suspender", confirm: false },
        { id: "reboot",   icon: "󰜉", label: "Reiniciar", confirm: true  },
        { id: "poweroff", icon: "󰐥", label: "Apagar",    confirm: true  }
    ]

    property int selected: 0
    property int armed: -1               // tarjeta esperando confirmación (-1 = ninguna)
    onSelectedChanged: armed = -1        // moverse cancela la confirmación

    Timer {
        id: disarm
        interval: Config.session.confirmTimeout
        onTriggered: root.armed = -1
    }

    readonly property int cw: Config.session.cardWidth
    readonly property int sp: Config.session.spacing
    readonly property int headerHeight: 20
    readonly property int gap: 10

    implicitWidth: actions.length * (cw + sp) - sp
    implicitHeight: headerHeight + gap + Config.session.cardHeight

    function activate(i) {
        const a = actions[i]
        if (!a) return
        if (a.confirm && armed !== i) {
            selected = i                  // primero: cambiar de tarjeta desarma
            armed = i
            disarm.restart()
            return
        }
        done()                            // cerrar la isla antes (al desbloquear ya está en la hora)
        Session.run(a.id)
    }

    // teclado: ←/→ o H/L, Enter; Esc lo maneja la isla
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) { selected = Math.max(0, selected - 1); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) { selected = Math.min(actions.length - 1, selected + 1); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { activate(selected); e.accepted = true }
    }

    Text {
        id: header
        height: root.headerHeight
        verticalAlignment: Text.AlignVCenter
        text: "Sesión · " + (Quickshell.env("USER") ?? "")
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 2
    }

    Row {
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        spacing: root.sp

        Repeater {
            model: root.actions

            delegate: Rectangle {
                id: card
                required property var modelData
                required property int index
                readonly property bool highlighted: index === root.selected
                readonly property bool isArmed: index === root.armed

                width: root.cw
                height: Config.session.cardHeight
                radius: Config.style.cardRadius
                color: isArmed ? Colors.selection : highlighted ? Colors.surfaceHover : Colors.surface
                border.width: isArmed ? 1 : 0
                border.color: Colors.border
                Behavior on color { ColorAnimation { duration: Config.anim.hover } }

                HoverHandler { onHoveredChanged: if (hovered) root.selected = card.index }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.activate(card.index)
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: card.modelData.icon
                        color: card.highlighted || card.isArmed ? Colors.foreground : Colors.foregroundDim
                        Behavior on color { ColorAnimation { duration: Config.anim.hover } }
                        font.family: Config.font.family
                        font.pixelSize: Config.session.iconSize
                        scale: card.isArmed ? 1.15 : 1
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: card.isArmed ? "¿Seguro?" : card.modelData.label
                        color: card.highlighted || card.isArmed ? Colors.foreground : Colors.foregroundDim
                        font.family: Config.font.family
                        font.pixelSize: Config.font.size - 2
                        font.weight: card.isArmed ? Font.Bold : Font.Normal
                    }
                }
            }
        }
    }
}
