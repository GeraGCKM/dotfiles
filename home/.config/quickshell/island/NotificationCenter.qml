import QtQuick
import Quickshell
import qs.config
import qs.services

Item {
    id: root

    readonly property int headerHeight: 26
    readonly property int gap: 10
    readonly property int maxInner: Config.center.maxHeight - Config.center.padding * 2

    implicitWidth: Config.center.width - Config.center.padding * 2
    implicitHeight: Notifs.count === 0
        ? headerHeight + gap + empty.implicitHeight
        : Math.min(maxInner, headerHeight + gap + list.contentHeight)

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ---------- encabezado ----------
    Item {
        id: header
        width: parent.width
        height: root.headerHeight

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: clock.date.toLocaleDateString(Qt.locale(Config.clock.locale), Config.clock.dateFormat)
            color: Colors.foreground
            font.family: Config.font.family
            font.pixelSize: Config.font.size
            font.weight: Config.font.weight
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notifs.count > 0
            height: 24
            width: clearLabel.implicitWidth + 20
            radius: Math.min(Config.style.cardRadius, height / 2)
            color: clearMouse.containsMouse ? Colors.surfaceActive : Colors.surface
            Behavior on color { ColorAnimation { duration: Config.anim.hover } }

            Text {
                id: clearLabel
                anchors.centerIn: parent
                text: "Limpiar"
                color: Colors.foreground
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 2
            }
            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Notifs.clearAll()
            }
        }
    }

    // ---------- vacío ----------
    Text {
        id: empty
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        anchors.horizontalCenter: parent.horizontalCenter
        visible: Notifs.count === 0
        text: "Sin notificaciones"
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 1
    }

    // ---------- lista (más nueva arriba) ----------
    ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        width: parent.width
        height: root.height - root.headerHeight - root.gap
        visible: Notifs.count > 0
        clip: true
        spacing: Config.center.itemSpacing
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel {
            objectProp: "id"
            values: Array.from(Notifs.list).reverse()
        }

        delegate: NotificationItem {
            required property var modelData
            width: list.width
            notification: modelData
        }

        // entrar/salir: escala + desvanecido; las demás se reacomodan
        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: 220; easing.type: Easing.OutCubic }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: 170; easing.type: Easing.InOutCubic }
                NumberAnimation { property: "scale"; to: 0.94; duration: 190; easing.type: Easing.InOutCubic }
            }
        }
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: 260; easing.type: Easing.OutCubic }
        }
    }
}
