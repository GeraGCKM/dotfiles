import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services

Item {
    id: root
    signal done()   // la isla se cierra al recibirlo

    property int tab: Wallpapers.currentSource()
    readonly property var source: Wallpapers.sources[tab]
    readonly property var files: Wallpapers.filesOf(source.id)
    property int selected: Math.max(0, files.indexOf(Wallpapers.current))

    readonly property int tw: Config.wallpapers.thumbWidth
    readonly property int th: Config.wallpapers.thumbHeight
    readonly property int sp: Config.wallpapers.spacing
    readonly property int headerHeight: 20
    readonly property int gap: 10

    implicitWidth: Math.max(Config.wallpapers.minWidth,
        Math.min(Config.wallpapers.maxWidth, files.length * (tw + sp) - sp))
    implicitHeight: headerHeight + gap + (files.length === 0 ? empty.implicitHeight : th + 8)

    function apply(i) {
        const f = files[i]
        if (!f) return
        Wallpapers.apply(f)
        done()
    }
    function select(i) {
        selected = Math.max(0, Math.min(files.length - 1, i))
        list.positionViewAtIndex(selected, ListView.Contain)
    }

    function goToTab(i) {
        const n = Wallpapers.sources.length
        tab = (i + n) % n
        selected = Math.max(0, files.indexOf(Wallpapers.current))
        Qt.callLater(() => list.positionViewAtIndex(selected, ListView.Contain))
    }

    // teclado: ←/→ o H/L, Enter; Tab (o ↑/↓, K/J) cambia de pestaña; C = color; Esc lo maneja la isla
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) { select(selected - 1); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) { select(selected + 1); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { apply(selected); e.accepted = true }
        else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Down || e.key === Qt.Key_J) { goToTab(tab + 1); e.accepted = true }
        else if (e.key === Qt.Key_Backtab || e.key === Qt.Key_Up || e.key === Qt.Key_K) { goToTab(tab - 1); e.accepted = true }
        else if (e.key === Qt.Key_C) { Colors.toggleDynamic(); e.accepted = true }
    }

    Component.onCompleted: {
        Wallpapers.ensureThumbs()
        list.positionViewAtIndex(selected, ListView.Contain)
    }

    // pestañas a la izquierda, interruptor de color a la derecha
    Item {
        id: header
        width: root.implicitWidth
        height: root.headerHeight

        Row {
            height: parent.height
            spacing: 16

            Repeater {
                model: Wallpapers.sources

                delegate: Text {
                    id: tabLabel
                    required property var modelData
                    required property int index
                    readonly property bool active: index === root.tab

                    height: root.headerHeight
                    verticalAlignment: Text.AlignVCenter
                    text: modelData.label + " · " + Wallpapers.filesOf(modelData.id).length
                    color: active || tabMouse.containsMouse ? Colors.foreground : Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 2

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Colors.accent
                        visible: tabLabel.active
                    }
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.goToTab(tabLabel.index)
                    }
                }
            }
        }

        Text {
            anchors.right: parent.right
            height: root.headerHeight
            verticalAlignment: Text.AlignVCenter
            text: Colors.dynamic ? "󰏘 Color" : "󰏘 Blanco y negro"
            color: colorMouse.containsMouse ? Colors.foreground
                 : Colors.dynamic ? Colors.accent : Colors.foregroundDim
            font.family: Config.font.family
            font.pixelSize: Config.font.size - 2

            MouseArea {
                id: colorMouse
                anchors.fill: parent
                hoverEnabled: true
                onClicked: Colors.toggleDynamic()
            }
        }
    }

    Text {
        id: empty
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        visible: root.files.length === 0
        text: "Nada por aquí: pon archivos en " + root.source.dir
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 1
    }

    ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        width: root.implicitWidth
        height: root.th + 8
        visible: root.files.length > 0
        orientation: ListView.Horizontal
        spacing: root.sp
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel { values: root.files }

        delegate: Item {
            id: cell
            required property string modelData
            required property int index
            readonly property bool isCurrent: modelData === Wallpapers.current
            readonly property bool highlighted: hover.hovered || index === root.selected

            width: root.tw
            height: root.th + 8

            ClippingRectangle {
                width: root.tw
                height: root.th
                radius: Config.island.radius
                color: Colors.surface
                scale: cell.highlighted ? 1.0 : 0.94
                opacity: cell.highlighted || cell.isCurrent ? 1 : 0.65
                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Image {
                    anchors.fill: parent
                    source: Wallpapers.thumbFor(cell.modelData)
                    sourceSize: Qt.size(root.tw * 2, root.th * 2)
                    asynchronous: true
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                }
            }

            // marca del wallpaper actual
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                width: 24
                height: 3
                radius: Math.min(Config.island.radius, height / 2)
                color: Colors.accent
                visible: cell.isCurrent
            }

            HoverHandler {
                id: hover
                onHoveredChanged: if (hovered) root.selected = cell.index
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.apply(cell.index)
            }
        }
    }
}
