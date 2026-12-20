import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import qs.island.sections

PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Config.island.screen) ?? Quickshell.screens[0]
    anchors.top: true

    // el ancho también crece mientras algo está expandido (la tira de wallpapers es ancha)
    implicitWidth: expandedAlive ? Math.max(Config.island.canvasWidth, overlayWidthFor("expanded") + 40) : Config.island.canvasWidth
    // el lienzo crece al expandir y se achica cuando terminó de cerrarse
    implicitHeight: expandedAlive ? Config.island.expandedCanvasHeight : Config.island.canvasHeight
    color: "transparent"

    exclusiveZone: Config.island.margin + Config.island.height
    WlrLayershell.namespace: "qs-island"
    WlrLayershell.keyboardFocus: expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region { item: capsule }

    // blur solo debajo de la cápsula; con esquinas redondeadas va 1 px hacia adentro
    // para que no se asome por la orilla
    readonly property int blurInset: capsule.radius > 0 ? 1 : 0
    BackgroundEffect.blurRegion: Region {
        x: Math.round(capsule.x) + root.blurInset
        y: Math.round(capsule.y) + root.blurInset
        width: Math.round(capsule.width) - root.blurInset * 2
        height: Math.round(capsule.height) - root.blurInset * 2
        radius: Math.max(0, Math.round(capsule.radius) - root.blurInset)
    }

    // rectángulo de la cápsula en coordenadas de pantalla (para ClickCatcher)
    readonly property rect capsuleRect: Qt.rect(
        (screen ? (screen.width - width) / 2 : 0) + capsule.x,
        capsule.y, capsule.width, capsule.height)

    readonly property var spring: ({ spring: Config.anim.spring, damping: Config.anim.damping, mass: Config.anim.mass })

    // ---------- estado de secciones ----------
    SectionController {
        id: ctl
        sections: Config.island.sections
        home: Config.island.home
    }

    // Secciones (compactas): nombre -> componente.
    readonly property var sectionComponents: ({
        "clock": clockSection,
        "music": musicSection,
        "notifications": notificationsSection,
        "wallpapers": wallpapersSection,
        "session": sessionSection
    })
    Component { id: clockSection; ClockSection {} }
    Component { id: musicSection; MusicSection {} }
    Component { id: notificationsSection; NotificationsSection {} }
    Component { id: wallpapersSection; WallpapersSection {} }
    Component { id: sessionSection; SessionSection {} }

    // Vistas expandidas: nombre de sección -> componente. Las que no estén aquí no se expanden.
    // Una vista puede emitir done() para cerrarse.
    readonly property var expandedComponents: ({
        "clock": overview,
        "notifications": notificationCenter,
        "music": musicPlayer,
        "wallpapers": wallpaperPicker,
        "session": sessionMenu
    })
    Component { id: overview; Overview {} }
    Component { id: notificationCenter; NotificationCenter {} }
    Component { id: musicPlayer; MusicPlayer {} }
    Component { id: wallpaperPicker; WallpaperPicker {} }
    Component { id: sessionMenu; SessionMenu {} }

    // ---------- posición de las secciones ----------
    // pos: 0..count-1 con decimales. Al arrastrar sigue al mouse sin animación;
    // si no, va a la sección actual con una curva suave (el contenido no rebota).
    property bool dragging: false
    property bool springOn: true      // se activa ANTES de soltar para que las animaciones tomen el cambio
    property real dragPos: 0

    property real pos: dragging ? withResistance(dragPos) : ctl.currentIndex
    Behavior on pos {
        enabled: root.springOn
        NumberAnimation { duration: Config.anim.contentDuration; easing.type: Easing.OutCubic }
    }

    function withResistance(p) {
        const last = ctl.count - 1
        if (p < 0) return p * Config.island.edgeResistance
        if (p > last) return last + (p - last) * Config.island.edgeResistance
        return p
    }

    // ancho de cada sección (dependencia: recalcular al crearse)
    property int widthsRevision: 0
    function sectionWidth(i) {
        widthsRevision
        const it = strip.itemAt(Math.max(0, Math.min(ctl.count - 1, i)))
        return (it ? it.implicitWidth : 0) + Config.island.padding * 2
    }
    function widthAt(p) {
        const i = Math.floor(p)
        const f = p - i
        const a = sectionWidth(i)
        const b = sectionWidth(i + 1)
        return a + (b - a) * f
    }

    // ancho base: al arrastrar sigue al mouse; si no, va con resorte al de la sección
    property real baseWidth: dragging ? widthAt(pos) : sectionWidth(ctl.currentIndex)
    Behavior on baseWidth {
        enabled: root.springOn
        SpringAnimation { spring: root.spring.spring; damping: root.spring.damping; mass: root.spring.mass }
    }

    // ---------- expandido ----------
    property bool expanded: false
    property string expandedName: ""

    function canExpand(name) { return root.expandedComponents[name] !== undefined }
    function expand(name) {
        if (!canExpand(name)) { console.log("sin vista expandida:", name); return }
        if (root.dragging) mouse.finishDrag(false)
        ctl.goToName(name)
        expandedName = name
        expanded = true
        capsule.forceActiveFocus()        // la vista toma el foco al cargarse (onLoaded)
    }
    function collapse() {
        if (!expanded) return
        const wasCenter = expandedName === "notifications"
        expanded = false
        if (wasCenter) Notifs.clearQueue()   // ya se vieron en el centro
        ctl.goHome()
    }
    function toggle(name) {
        if (expanded && expandedName === name) collapse()
        else expand(name)
    }

    // popups en pausa mientras algo está expandido
    Binding { target: Notifs; property: "paused"; value: root.expanded }

    // ---------- capas: "expanded" > "notification" > "osd" ----------
    property bool osdVisible: false
    Timer {
        id: osdTimer
        interval: Config.osd.timeout
        onTriggered: root.osdVisible = false
    }
    Connections {
        target: Audio
        function onAdjusted() { root.osdVisible = true; osdTimer.restart() }
    }

    readonly property string overlay:
        expanded ? "expanded"
        : Notifs.current ? "notification"
        : osdVisible ? "osd"
        : ""
    property string lastOverlay: "osd"          // se conserva al cerrar, para animar la salida
    onOverlayChanged: if (overlay !== "") lastOverlay = overlay

    property real overlayProgress: overlay !== "" ? 1 : 0
    Behavior on overlayProgress { SpringAnimation { spring: root.spring.spring; damping: root.spring.damping; mass: root.spring.mass } }
    readonly property real overlayMix: Math.max(0, Math.min(1, overlayProgress))   // sin rebote, para opacidades

    // vista expandida viva (abierta o terminando de cerrarse)
    readonly property bool expandedAlive: overlay === "expanded" || (lastOverlay === "expanded" && overlayProgress > 0.02)

    function overlayWidthFor(kind) {
        if (kind === "expanded") return expandedLoader.item ? expandedLoader.item.implicitWidth + Config.center.padding * 2 : Config.osd.width
        if (kind === "notification") return Config.notifs.width
        return Config.osd.width
    }
    function overlayHeightFor(kind) {
        if (kind === "expanded") return expandedLoader.item ? expandedLoader.item.implicitHeight + Config.center.padding * 2 : Config.island.height
        if (kind === "notification") return popup.targetHeight
        return Config.island.height
    }

    property real overlayW: overlayWidthFor(lastOverlay)
    Behavior on overlayW { SpringAnimation { spring: root.spring.spring; damping: root.spring.damping; mass: root.spring.mass } }
    property real overlayH: overlayHeightFor(lastOverlay)
    Behavior on overlayH { SpringAnimation { spring: root.spring.spring; damping: root.spring.damping; mass: root.spring.mass } }

    // fundido entre contenidos de capa
    property real osdSel: lastOverlay === "osd" ? 1 : 0
    Behavior on osdSel { NumberAnimation { duration: 150 } }
    property real notifSel: lastOverlay === "notification" ? 1 : 0
    Behavior on notifSel { NumberAnimation { duration: 150 } }
    property real expSel: lastOverlay === "expanded" ? 1 : 0
    Behavior on expSel { NumberAnimation { duration: 150 } }

    // ---------- popups de notificación: ir a su sección; al terminar, volver a la hora ----------
    Timer {
        id: popupTimer
        interval: Config.notifs.timeout
        onTriggered: Notifs.finishCurrent()
    }
    function armPopupTimer() {
        if (Notifs.current && !Notifs.currentIsCritical && !popup.hovered) popupTimer.restart()
        else popupTimer.stop()
    }
    Connections {
        target: Notifs
        function onCurrentChanged() {
            if (root.dragging) mouse.finishDrag(false)
            if (Notifs.current) ctl.goToName("notifications")
            else if (Notifs.queued === 0 && !root.expanded) ctl.goHome()
            root.armPopupTimer()
        }
    }

    // canción nueva: mostrar la sección de música (vuelve sola a la hora)
    Connections {
        target: Media
        function onTrackChanged() {
            if (root.overlay === "" && !root.dragging && !mouse.containsMouse)
                ctl.goToName("music")
        }
    }

    // la vista expandida pide cerrarse
    Connections {
        target: expandedLoader.item
        ignoreUnknownSignals: true
        function onDone() { root.collapse() }
    }

    // ---------- clic sin arrastre ----------
    // primero decide la sección (p. ej. un workspace); si no lo usa, se expande
    function handleClick(area, m) {
        const loader = strip.itemAt(ctl.currentIndex)
        const section = loader ? loader.item : null
        if (section && typeof section.handleClick === "function") {
            const p = area.mapToItem(section, m.x, m.y)
            if (section.handleClick(p.x, p.y)) return
        }
        root.expand(ctl.current)
    }

    // ---------- regreso automático a "home" ----------
    Timer {
        interval: Config.island.returnDelay
        running: !ctl.atHome && !mouse.containsMouse && !root.dragging && root.overlay === ""
        onTriggered: ctl.goHome()
    }

    // ---------- clic derecho + rueda: una sección por clic de la rueda ----------
    property int wheelAcc: 0
    Timer {
        id: wheelReset
        interval: 400
        onTriggered: root.wheelAcc = 0
    }

    // ---------- IPC ----------
    IpcHandler {
        target: "island"
        function next(): void { ctl.next() }
        function prev(): void { ctl.prev() }
        function home(): void { root.collapse(); ctl.goHome() }
        function select(name: string): void { ctl.goToName(name) }
        function toggle(name: string): void { root.toggle(name) }
        function collapse(): void { root.collapse() }
        function dismiss(): void { Notifs.dismissCurrent() }
    }

    // ---------- cápsula ----------
    Rectangle {
        id: capsule
        anchors.horizontalCenter: parent.horizontalCenter
        y: Config.island.margin
        width: root.baseWidth + (root.overlayW - root.baseWidth) * root.overlayProgress
        height: Config.island.height + (root.overlayH - Config.island.height) * root.overlayProgress
        radius: Math.min(Config.island.radius, height / 2)
        color: Colors.background
        border.width: Config.island.borderWidth
        border.color: Colors.border
        clip: true

        // Esc cierra; las teclas que la vista expandida no usa suben hasta aquí
        Keys.onEscapePressed: root.collapse()

        Repeater {
            id: strip
            model: ctl.sections
            onItemAdded: root.widthsRevision++

            delegate: Loader {
                required property int index
                required property string modelData

                // distancia a la sección visible: en ±1 queda justo fuera de la cápsula
                readonly property real offset: index - root.pos

                sourceComponent: root.sectionComponents[modelData] ?? null
                y: (capsule.height - height) / 2
                x: (capsule.width - width) / 2 + offset * ((capsule.width + width) / 2 + 8)
                opacity: Math.max(0, 1 - Math.abs(offset)) * (1 - root.overlayMix)
                visible: Math.abs(offset) < 1 && opacity > 0.01
            }
        }

        OsdVolume {
            anchors.centerIn: parent
            width: Config.osd.width - Config.island.padding * 2
            opacity: root.overlayMix * root.osdSel
            visible: opacity > 0.01
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            // izquierdo: clic y arrastre; medio: play/pausa; derecho: solo para clic derecho + rueda
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

            property real startX: 0
            property int startIndex: 0
            property bool moved: false

            // al soltar: pasa de sección si cruzó el umbral; si no, regresa
            function finishDrag(commit) {
                const offset = root.dragPos - startIndex
                root.springOn = true          // primero: que las animaciones tomen lo que sigue
                root.dragging = false
                if (!commit) return
                const whole = Math.trunc(offset)
                const frac = Math.abs(offset - whole)
                const steps = whole + (frac >= Config.island.swipeThreshold ? Math.sign(offset) : 0)
                ctl.goTo(startIndex + steps)
            }

            onPressed: m => {
                if (m.button !== Qt.LeftButton) return
                startX = mapToItem(null, m.x, m.y).x     // coordenadas de ventana (la cápsula cambia de ancho)
                startIndex = ctl.currentIndex
                moved = false
            }
            // sin cancelación vertical: mientras el clic siga presionado, el arrastre sigue
            // aunque el cursor salga de la isla
            onPositionChanged: m => {
                if (!(pressedButtons & Qt.LeftButton) || root.overlay !== "") return
                const dx = mapToItem(null, m.x, m.y).x - startX
                if (!moved && Math.abs(dx) > 4) {
                    moved = true
                    root.springOn = false
                    root.dragPos = startIndex
                    root.dragging = true
                }
                if (root.dragging) root.dragPos = startIndex - dx / Config.island.swipeDistance
            }
            onReleased: m => {
                if (m.button === Qt.MiddleButton) { Media.togglePlaying(); return }
                if (m.button === Qt.RightButton) return     // el derecho no hace nada al soltarse
                if (root.dragging) { finishDrag(true); return }
                if (moved || root.overlay !== "") return
                root.handleClick(mouse, m)
            }
            onCanceled: if (root.dragging) finishDrag(false)

            // rueda: sola = volumen; con el clic derecho presionado (o rueda horizontal) = sección.
            // (Shift no sirve aquí: la isla no tiene el foco del teclado y no ve los modificadores)
            onWheel: w => {
                if (root.overlay === "expanded") return
                const d = w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x
                if (d === 0) return
                const rightHeld = (w.buttons & Qt.RightButton) || (mouse.pressedButtons & Qt.RightButton)
                const sideways = rightHeld || (w.angleDelta.x !== 0 && w.angleDelta.y === 0)
                if (sideways) {
                    if (root.overlay !== "") return
                    root.wheelAcc += d
                    while (root.wheelAcc >= 120) { ctl.prev(); root.wheelAcc -= 120 }
                    while (root.wheelAcc <= -120) { ctl.next(); root.wheelAcc += 120 }
                    wheelReset.restart()
                    return
                }
                Audio.adjust(d > 0 ? Config.osd.step : -Config.osd.step)
            }
        }

        // ---- encima de la MouseArea: tienen sus propios clics ----
        NotificationPopup {
            id: popup
            anchors.top: parent.top
            anchors.topMargin: Config.notifs.padding
            anchors.horizontalCenter: parent.horizontalCenter
            width: Config.notifs.width - Config.notifs.padding * 2
            info: Notifs.shown
            opacity: root.overlayMix * root.notifSel
            visible: opacity > 0.01
            enabled: root.overlay === "notification"
            onHoveredChanged: root.armPopupTimer()
        }

        Loader {
            id: expandedLoader
            anchors.top: parent.top
            anchors.topMargin: Config.center.padding
            anchors.horizontalCenter: parent.horizontalCenter
            active: root.expandedAlive
            sourceComponent: root.expandedComponents[root.expandedName] ?? null
            opacity: root.overlayMix * root.expSel
            visible: opacity > 0.01
            enabled: root.overlay === "expanded"
            onLoaded: item.forceActiveFocus()
        }
    }
}
