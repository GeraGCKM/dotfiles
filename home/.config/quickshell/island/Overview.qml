import QtQuick
import Quickshell
import qs.config
import qs.services

Item {
    id: root
    signal done()   // la isla se cierra al recibirlo

    readonly property var ids: Compositor.focusedOutputWorkspaceIds
    property int selected: Math.max(0, ids.findIndex(id => {
        const ws = Compositor.workspaceById[id]
        return ws && ws.active
    }))

    readonly property int cardW: Config.overview.cardWidth
    readonly property int sp: Config.overview.spacing
    readonly property int perRow: Math.max(1, Math.floor((Config.overview.maxWidth + sp) / (cardW + sp)))
    readonly property int headerHeight: 20
    readonly property int gap: 10

    // cuántos íconos caben en una tarjeta (margen 10 a cada lado, 4 entre íconos)
    readonly property int iconsFit: Math.max(1, Math.floor((cardW - 20 + 4) / (Config.overview.iconSize + 4)))

    implicitWidth: Math.max(cardW, Math.min(ids.length, perRow) * (cardW + sp) - sp)
    implicitHeight: headerHeight + gap + flow.implicitHeight

    function activate(i) {
        const id = ids[i]
        if (id === undefined) return
        Compositor.focusWorkspace(id)
        done()
    }

    // teclado: ←/→ o H/L, Enter; Esc lo maneja la isla
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Left || e.key === Qt.Key_H) { selected = Math.max(0, selected - 1); e.accepted = true }
        else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) { selected = Math.min(ids.length - 1, selected + 1); e.accepted = true }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { activate(selected); e.accepted = true }
    }

    Text {
        id: header
        height: root.headerHeight
        verticalAlignment: Text.AlignVCenter
        text: "Workspaces · " + Compositor.focusedOutput
        color: Colors.foregroundDim
        font.family: Config.font.family
        font.pixelSize: Config.font.size - 2
    }

    Flow {
        id: flow
        anchors.top: header.bottom
        anchors.topMargin: root.gap
        width: root.implicitWidth
        spacing: root.sp

        Repeater {
            model: ScriptModel { values: root.ids }

            delegate: Rectangle {
                id: card
                required property var modelData      // id del workspace
                required property int index
                readonly property var ws: Compositor.workspaceById[modelData] ?? null
                readonly property var wins: Compositor.windowsByWorkspace[modelData] ?? []
                readonly property bool active: !!ws && ws.active
                readonly property bool highlighted: hover.hovered || index === root.selected
                // si no caben todas, se deja lugar para "+N"
                readonly property int shown: wins.length <= root.iconsFit ? wins.length : root.iconsFit - 1

                width: root.cardW
                height: Config.overview.cardHeight
                radius: Config.style.cardRadius
                clip: true
                color: active ? Colors.selection : highlighted ? Colors.surfaceHover : Colors.surface
                border.width: active ? 1 : 0
                border.color: Colors.border
                Behavior on color { ColorAnimation { duration: Config.anim.hover } }

                HoverHandler {
                    id: hover
                    onHoveredChanged: if (hovered) root.selected = card.index
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.activate(card.index)
                }

                Text {
                    x: 10
                    y: 8
                    text: card.ws ? (card.ws.name || card.ws.idx) : ""
                    color: card.active ? Colors.foreground : Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 2
                    font.weight: card.active ? Config.font.weight : Font.Normal
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 6
                    visible: card.wins.length === 0
                    text: "vacío"
                    color: Colors.foregroundFaint
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 3
                }

                Row {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    spacing: 4

                    Repeater {
                        model: card.wins.slice(0, card.shown)
                        delegate: Image {
                            required property var modelData
                            width: Config.overview.iconSize
                            height: width
                            source: Apps.iconFor(modelData.appId)
                            sourceSize: Qt.size(width, height)
                            asynchronous: true
                            opacity: modelData.id === Compositor.focusedWindowId ? 1 : 0.7
                            MouseArea {
                                anchors.fill: parent
                                onClicked: { Compositor.focusWindow(parent.modelData.id); root.done() }
                            }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: card.wins.length > card.shown
                        text: "+" + (card.wins.length - card.shown)
                        color: Colors.foregroundDim
                        font.family: Config.font.family
                        font.pixelSize: Config.font.size - 3
                    }
                }
            }
        }
    }
}
