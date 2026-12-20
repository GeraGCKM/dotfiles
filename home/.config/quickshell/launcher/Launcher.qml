import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services

// Launcher tipo fuzzel. Se abre en el monitor con foco.
// Sin fundidos de opacidad (el blur no se desvanece): al abrir, la caja baja un poco
// mientras se despliega. Posición y alto siempre en píxeles enteros para que el blur coincida.
PanelWindow {
    id: root

    property bool opened: false

    // 0 = solo la búsqueda, 1 = desplegado. Al cerrar vuelve a 0 sin animar, para la próxima vez.
    property real progress: opened ? 1 : 0
    Behavior on progress {
        enabled: root.opened
        SpringAnimation { spring: Config.anim.spring; damping: Config.anim.damping; mass: Config.anim.mass }
    }

    // entrada: la caja baja `enterOffset` px hasta su lugar
    readonly property int enterOffset: 12
    property real enter: opened ? 1 : 0
    Behavior on enter {
        enabled: root.opened
        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
    }

    property string targetScreen: Config.island.screen
    screen: Quickshell.screens.find(s => s.name === targetScreen) ?? Quickshell.screens[0]

    visible: opened
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-launcher"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region {
        item: box
        radius: Config.launcher.radius
    }

    // ---------- estado ----------
    property int selected: 0
    readonly property var results: Apps.search(query.text, 100000)   // todas las coincidencias
    onResultsChanged: selected = 0
    onSelectedChanged: list.positionViewAtIndex(selected, ListView.Contain)

    function openLauncher() {
        targetScreen = Compositor.focusedOutput || Config.island.screen
        query.text = ""
        selected = 0
        opened = true
        Qt.callLater(() => query.forceActiveFocus())
    }
    function closeLauncher() { opened = false }
    function toggle() { opened ? closeLauncher() : openLauncher() }

    function move(d) {
        if (results.length === 0) return
        selected = (selected + d + results.length) % results.length
    }
    function launch(i) {
        const e = results[i]
        if (!e) return
        Apps.launch(e)
        closeLauncher()
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle() }
        function close(): void { root.closeLauncher() }
    }

    // fondo: clic fuera de la caja cierra
    MouseArea {
        anchors.fill: parent
        onClicked: root.closeLauncher()
    }

    // ---------- caja ----------
    readonly property int pad: Config.launcher.padding
    readonly property int rowH: Config.launcher.rowHeight

    // alto de la lista: animado corto cuando cambian los resultados
    property real listHeight: Math.min(results.length, Config.launcher.maxResults) * rowH
    Behavior on listHeight { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    readonly property real collapsedHeight: rowH + pad * 2
    readonly property real fullHeight: rowH + pad * 2
        + (results.length > 0 ? 8 + listHeight : 0)
        + (results.length === 0 && query.text !== "" ? 8 + rowH : 0)

    Rectangle {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        // enteros: si no, el blur (que va por píxel entero) asoma una línea en la orilla
        y: Math.round(parent.height * Config.launcher.topRatio - (1 - root.enter) * root.enterOffset)
        width: Config.launcher.width
        height: Math.round(root.collapsedHeight + (root.fullHeight - root.collapsedHeight) * root.progress)
        radius: Config.launcher.radius
        color: Colors.background
        border.width: Config.launcher.borderWidth
        border.color: Colors.border
        clip: true

        // que los clics dentro de la caja no la cierren
        MouseArea { anchors.fill: parent }

        // ---- búsqueda ----
        Item {
            id: searchRow
            x: root.pad
            y: root.pad
            width: box.width - root.pad * 2
            height: root.rowH

            Text {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"
                color: Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: Config.font.size + 4
            }
            TextInput {
                id: query
                anchors.left: searchIcon.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                color: Colors.foreground
                selectionColor: Colors.foreground
                selectedTextColor: "#000000"
                font.family: Config.font.family
                font.pixelSize: Config.font.size + 2
                clip: true

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: query.text === ""
                    text: "Buscar…"
                    color: Colors.foregroundFaint
                    font: query.font
                }

                Keys.onPressed: e => {
                    const ctrl = e.modifiers & Qt.ControlModifier
                    if (e.key === Qt.Key_Escape) { root.closeLauncher(); e.accepted = true }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.launch(root.selected); e.accepted = true }
                    else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab
                             || (ctrl && (e.key === Qt.Key_J || e.key === Qt.Key_N))) { root.move(1); e.accepted = true }
                    else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab
                             || (ctrl && (e.key === Qt.Key_K || e.key === Qt.Key_P))) { root.move(-1); e.accepted = true }
                }
            }
        }

        // ---- resultados (con scroll) ----
        ListView {
            id: list
            anchors.top: searchRow.bottom
            anchors.topMargin: 8
            x: root.pad
            width: box.width - root.pad * 2
            height: root.listHeight
            visible: count > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.results

            delegate: Rectangle {
                id: row
                required property var modelData
                required property int index

                width: list.width
                height: root.rowH
                radius: Math.min(Config.launcher.radius, height / 2)
                color: index === root.selected ? Colors.surfaceActive : "transparent"

                Image {
                    id: icon
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: Config.launcher.iconSize
                    height: width
                    source: Apps.iconOf(row.modelData)
                    sourceSize: Qt.size(width, height)
                    asynchronous: true
                }
                Text {
                    id: name
                    anchors.left: icon.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name
                    color: row.index === root.selected ? Colors.foreground : Colors.foregroundDim
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size
                    font.weight: row.index === root.selected ? Config.font.weight : Font.Normal
                }
                Text {
                    anchors.left: name.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.genericName
                    elide: Text.ElideRight
                    color: Colors.foregroundFaint
                    font.family: Config.font.family
                    font.pixelSize: Config.font.size - 2
                }

                HoverHandler { onHoveredChanged: if (hovered) root.selected = row.index }
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.launch(row.index)
                }
            }
        }

        Text {
            anchors.top: searchRow.bottom
            anchors.topMargin: 8
            x: root.pad + 8
            height: root.rowH
            visible: root.results.length === 0 && query.text !== ""
            verticalAlignment: Text.AlignVCenter
            text: "Sin resultados"
            color: Colors.foregroundDim
            font.family: Config.font.family
            font.pixelSize: Config.font.size - 1
        }
    }
}
