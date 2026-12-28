import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Launcher: solo la barra; crece al escribir (o tras un momento, con las apps más usadas).
// Se abre en el monitor con foco. Apps primero, archivos debajo.
// El blur no se puede desvanecer, solo está o no: por eso la caja también cambia de tamaño al
// entrar y salir, siempre en píxeles enteros para que el blur coincida con ella.
PanelWindow {
    id: root

    property bool opened: false

    // 0 = cerrado, 1 = en su lugar. La ventana sigue viva hasta que termina la salida.
    Spring {
        id: enter
        speed: Config.launcher.enterSpeed
        damping: Config.launcher.damping
        precision: 0.01
    }
    readonly property real shown: Math.max(0, Math.min(1, enter.value))
    readonly property real fade: Math.min(1, shown * 2)   // el negro llega antes que el tamaño

    property string targetScreen: Config.island.screen
    screen: Quickshell.screens.find(s => s.name === targetScreen) ?? Quickshell.screens[0]

    visible: opened || enter.value > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-launcher"
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: opened ? null : noInput                         // al cerrar, los clics ya pasan de largo
    Region { id: noInput }

    // blur por dentro del borde: el borde es translúcido y con blur debajo se ve como si asomara
    // (con esquinas redondeadas y sin borde, igual 1 px hacia adentro, para que no asome en las curvas)
    readonly property int blurInset: Math.max(Config.launcher.borderWidth, Config.launcher.radius > 0 ? 1 : 0)
    // se quita en cuanto la caja se está desvaneciendo, y al abrir llega cuando ya casi es sólida:
    // más abajo se vería un rectángulo difuminado sin caja; con la caja aún oscura el salto se nota menos
    readonly property bool blurred: fade >= 0.75
    BackgroundEffect.blurRegion: blurred ? blurArea : null
    Region {
        id: blurArea
        x: box.x + root.blurInset
        y: box.y + root.blurInset
        width: box.width - root.blurInset * 2
        height: box.height - root.blurInset * 2
        radius: Math.max(0, Config.launcher.radius - root.blurInset)
    }

    // ---------- estado ----------
    property bool browsing: false      // lista a la vista aunque no haya texto
    property int selected: 0
    property var rows: []              // [{ key, app } o { key, file }]
    readonly property string typed: query.text.trim()
    readonly property bool listOpen: typed !== "" || browsing

    // solo mientras está abierto: durante la salida no cambia nada
    function refresh() {
        if (!opened) return
        const apps = typed === "" && !browsing ? []
            : Apps.search(typed, typed.length < Config.launcher.fileMinChars ? 100000 : Config.launcher.maxApps)
        const files = typed !== "" ? Files.results : []
        const key = rows[selected]?.key
        rows = apps.map(e => ({ key: "app:" + e.id, app: e }))
            .concat(files.map(f => ({ key: "file:" + f.path, file: f })))
        // lo elegido sigue siendo lo mismo aunque lleguen archivos
        selected = Math.max(0, rows.findIndex(r => r.key === key))
        fitHeight()
    }
    onTypedChanged: {
        if (!opened) return
        if (typed !== "") browsing = true
        Files.search(typed)
        refresh()
        selected = 0
        list.toTop()
    }
    onBrowsingChanged: refresh()
    onSelectedChanged: list.reveal(selected)
    Connections {
        target: Files
        function onResultsChanged() { root.refresh() }
    }
    Connections {
        target: Apps
        function onAllChanged() { root.refresh() }
    }
    Timer {
        interval: Config.launcher.suggestDelay
        running: root.opened && !root.listOpen
        onTriggered: root.browsing = true
    }

    function openLauncher() {
        const target = Compositor.focusedOutput || Config.island.screen
        if (target !== targetScreen) enter.jump(0)        // en otro monitor empieza de nuevo
        targetScreen = target
        const fresh = enter.value <= 0
        query.text = ""
        browsing = false
        rows = []
        shrinkDelay.stop()
        heightRows = 0
        selected = 0
        mousePos = null
        opened = true
        if (fresh) {
            boxHeight.snap()
            marker.snap()
        }
        list.toTop()
        enter.target = 1
        query.forceActiveFocus()
    }
    function closeLauncher() {
        if (!opened) return
        opened = false
        shrinkDelay.stop()
        Files.clear()
        enter.target = 0
    }
    function toggle() { opened ? closeLauncher() : openLauncher() }

    function move(d) {
        if (!listOpen) { browsing = true; return }        // la primera flecha solo muestra la lista
        if (rows.length === 0) return
        selected = (selected + d + rows.length) % rows.length
    }
    function launch(i) {
        const r = rows[i]
        if (!opened || !r) return
        if (r.app) Apps.launch(r.app)
        else Files.open(r.file)
        closeLauncher()
    }

    // el mouse solo elige si de verdad se movió, no porque una fila apareció debajo de él
    property var mousePos: null
    function mouseOver(i, p) {
        const moved = mousePos !== null && (mousePos.x !== p.x || mousePos.y !== p.y)
        mousePos = p
        if (moved && opened) selected = i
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

    // ---------- profundidad: sombra ----------
    // en cuatro tiras alrededor de la caja: debajo de ella solo queda el blur
    Outside { box: box; shown: root.shown; width: parent.width; height: box.y }
    Outside { box: box; shown: root.shown; y: box.y + box.height; width: parent.width; height: parent.height - y }
    Outside { box: box; shown: root.shown; y: box.y; width: box.x; height: box.height }
    Outside { box: box; shown: root.shown; x: box.x + box.width; y: box.y; width: parent.width - x; height: box.height }

    // ---------- caja ----------
    readonly property int pad: Config.launcher.padding
    readonly property int rowH: Config.launcher.rowHeight
    readonly property int gap: 8

    readonly property int maxHeight: pad * 2 + rowH + gap + Config.launcher.maxResults * rowH
    readonly property int visibleRows: Math.min(rows.length, Config.launcher.maxResults)
    // crece de inmediato; para achicarse espera a que dejes de teclear y lleguen los archivos,
    // así hace un solo movimiento en vez de encogerse y volver a crecer
    property int heightRows: 0
    function fitHeight() {
        if (visibleRows < heightRows) { shrinkDelay.restart(); return }
        shrinkDelay.stop()
        heightRows = visibleRows
    }
    Timer {
        id: shrinkDelay
        interval: Config.launcher.shrinkDelay
        onTriggered: Files.busy ? restart() : root.heightRows = root.visibleRows
    }
    Spring {
        id: boxHeight
        speed: Config.launcher.heightSpeed
        damping: Config.launcher.damping
        // sin resultados: una fila para decirlo
        target: root.rowH + root.pad * 2
            + (root.listOpen ? root.gap + Math.max(1, root.heightRows) * root.rowH : 0)
    }

    Rectangle {
        id: box
        // se encoge hacia su centro; lo de adentro no se mueve, solo se descubre
        readonly property int fullHeight: Math.round(boxHeight.value)
        readonly property real shrink: (1 - Config.launcher.enterScale) / 2 * (1 - root.shown)
        readonly property int insetX: Math.round(Config.launcher.width * shrink)
        readonly property int insetY: Math.round(fullHeight * shrink)

        x: Math.round((parent.width - Config.launcher.width) / 2) + insetX
        // centrada cuando está abierta al máximo; con menos filas empieza en el mismo lugar y no se mueve
        y: Math.max(0, Math.round((parent.height - root.maxHeight) / 2)) + insetY
        width: Config.launcher.width - insetX * 2
        height: fullHeight - insetY * 2
        radius: Config.launcher.radius
        color: Colors.background
        opacity: root.fade
        clip: true

        // que los clics dentro de la caja no la cierren
        MouseArea { anchors.fill: parent }

        Item {
            id: content
            x: -box.insetX
            y: -box.insetY
            width: Config.launcher.width

            // ---- búsqueda ----
            Item {
                x: root.pad
                y: root.pad
                width: content.width - root.pad * 2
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
                    focus: true
                    readOnly: !root.opened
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
            Flickable {
                id: list
                x: root.pad
                y: root.pad + root.rowH + root.gap
                width: content.width - root.pad * 2
                height: root.visibleRows * root.rowH
                contentHeight: root.rows.length * root.rowH
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                onMovementStarted: scroll.jump(contentY)

                function toTop() { scroll.jump(0); contentY = 0 }
                // que la fila quede a la vista
                function reveal(i) {
                    const from = scroll.running ? scroll.target : contentY
                    const to = Math.max((i + 1) * root.rowH - height, Math.min(i * root.rowH, from))
                    if (to === from) return
                    if (!scroll.running) scroll.jump(contentY)
                    scroll.target = Math.max(0, to)
                }
                Spring {
                    id: scroll
                    speed: Config.launcher.selectionSpeed
                    damping: 0.99                  // sin pasarse: en las orillas se notaría
                    onValueChanged: if (running) list.contentY = value
                }

                Rectangle {
                    y: marker.value
                    width: list.width
                    height: root.rowH
                    radius: Math.min(Config.launcher.radius, height / 2)
                    color: Colors.selection
                    visible: root.rows.length > 0
                    Spring {
                        id: marker
                        target: root.selected * root.rowH
                        speed: Config.launcher.selectionSpeed
                        damping: Config.launcher.damping
                    }
                }

                Repeater {
                    // conserva las filas que siguen: solo cambian de lugar
                    model: ScriptModel {
                        values: root.rows
                        objectProp: "key"
                    }

                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool current: index === root.selected
                        readonly property var app: modelData.app ?? null
                        readonly property var file: modelData.file ?? null
                        readonly property bool near: y + height >= list.contentY - 80
                                                     && y <= list.contentY + list.height + 80
                        property bool ready: false

                        width: list.width
                        height: root.rowH
                        y: index * root.rowH
                        Behavior on y {
                            enabled: row.ready
                            NumberAnimation { duration: Config.launcher.rowDuration; easing.type: Easing.OutCubic }
                        }
                        Component.onCompleted: ready = true
                        NumberAnimation on opacity { from: 0; to: 1; duration: 90 }

                        Image {
                            id: icon
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: Config.launcher.iconSize
                            height: width
                            source: !row.near ? "" : row.app ? Apps.iconOf(row.app) : row.file ? Files.iconOf(row.file) : ""
                            sourceSize: Qt.size(width, height)
                            asynchronous: true
                        }
                        Text {
                            id: name
                            anchors.left: icon.right
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, row.width - x - 8)
                            textFormat: Text.PlainText
                            elide: Text.ElideMiddle
                            text: row.app?.name ?? row.file?.name ?? ""
                            color: row.current ? Colors.foreground : Colors.foregroundDim
                            font.family: Config.font.family
                            font.pixelSize: Config.font.size
                            font.weight: row.current ? Config.font.weight : Font.Normal
                        }
                        Text {
                            anchors.left: name.right
                            anchors.leftMargin: 10
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            visible: width > 20
                            textFormat: Text.PlainText
                            text: row.app?.genericName ?? row.file?.dir ?? ""
                            elide: row.app ? Text.ElideRight : Text.ElideMiddle
                            color: Colors.foregroundFaint
                            font.family: Config.font.family
                            font.pixelSize: Config.font.size - 2
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.mouseOver(row.index, mapToItem(null, mouseX, mouseY))
                            onPositionChanged: m => root.mouseOver(row.index, mapToItem(null, m.x, m.y))
                            onClicked: root.launch(row.index)
                        }
                    }
                }
            }

            Text {
                x: root.pad + 8
                y: list.y
                height: root.rowH
                visible: root.typed !== "" && root.rows.length === 0 && !Files.busy
                verticalAlignment: Text.AlignVCenter
                text: "Sin resultados"
                color: Colors.foregroundDim
                font.family: Config.font.family
                font.pixelSize: Config.font.size - 1
            }
        }

        // encima de todo, para que las filas no lo tapen
        Rectangle {
            anchors.fill: parent
            radius: box.radius
            color: "transparent"
            border.width: Config.launcher.borderWidth
            border.color: Colors.border
        }
    }
}
