import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services

Item {
    id: root
    signal done()   // la isla se cierra al recibirlo

    readonly property var files: Wallpapers.files
    property int selected: Math.max(0, files.indexOf(Wallpapers.current))

    readonly property int tw: Config.wallpapers.thumbWidth
    readonly property int th: Config.wallpapers.thumbHeight
    readonly property int sp: Config.wallpapers.spacing
    readonly property int headerHeight: 20
    readonly property int gap: 10

    implicitWidth: files.length === 0 ? 300
        : Math.min(Config.wallpapers.maxWidth, files.length * (tw + sp) - sp)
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

    // teclado: ←/→ o H/L, Enter; Esc lo maneja la isla
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) { select(selected - 1); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) { select(selected + 1); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { apply(selected); e.accepted = true }
    }

    Component.onCompleted: {
        Wallpapers.ensureThumbs()
        list.positionViewAtIndex(selected, ListView.Contain)
    }

    Text {
        id: header
        height: root.headerHeight
        verticalAlignment: Text.AlignVCenter
        text: "Wallpapers · " + root.files.length
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 2
    }

    Text {
        id: empty
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        visible: root.files.length === 0
        text: "No hay imágenes en " + Config.wallpapers.dir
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
                color: Colors.foreground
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
