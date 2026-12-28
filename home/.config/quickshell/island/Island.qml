import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components
import qs.island.sections

PanelWindow {
    id: root

    screen: Quickshell.screens.find(s => s.name === Config.island.screen) ?? Quickshell.screens[0]
    anchors.top: true

    // lienzo fijo, donde cabe la vista más grande: cambiarle el tamaño al abrir la hacía parpadear.
    // Lo transparente no estorba: los clics (mask) y el blur solo cuentan sobre la cápsula.
    implicitWidth: Math.max(Config.island.canvasWidth,
        Math.max(Config.wallpapers.maxWidth, Config.overview.maxWidth) + Config.center.padding * 2 + 40)
    implicitHeight: Config.island.canvasHeight
    color: "transparent"

    exclusiveZone: Config.island.margin + Config.island.height
    WlrLayershell.namespace: "qs-island"
    WlrLayershell.keyboardFocus: expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    mask: Region { item: capsule }

    // blur solo debajo de la cápsula; sus esquinas redondeadas son 1 px más grandes para que no se asome
    function blurCorner(r) { return r > 0 ? r + 1 : 0 }
    BlurRect { id: blurRect; box: capsule }
    BackgroundEffect.blurRegion: Region {
        x: blurRect.value.x
        y: blurRect.value.y
        width: blurRect.value.width
        height: blurRect.value.height
        topLeftRadius: root.blurCorner(Config.island.topLeftRadius)
        topRightRadius: root.blurCorner(Config.island.topRightRadius)
        bottomLeftRadius: root.blurCorner(Config.island.bottomLeftRadius)
        bottomRightRadius: root.blurCorner(Config.island.bottomRightRadius)
    }

    // rectángulo de la cápsula en coordenadas de pantalla (para ClickCatcher)
    readonly property rect capsuleRect: Qt.rect(
        (screen ? (screen.width - width) / 2 : 0) + capsule.x,
        capsule.y, capsule.width, capsule.height)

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
    // Con algo encima (vista, popup, OSD) la tira se queda quieta mientras se desvanece,
    // y ya escondida se acomoda de una vez.
    property bool dragging: false
    property bool springOn: true      // se activa ANTES de soltar para que las animaciones tomen el cambio
    property real dragPos: 0
    property int stripIndex: ctl.homeIndex
    property bool stripSnap: false

    property real pos: dragging ? withResistance(dragPos) : stripIndex
    Behavior on pos {
        enabled: root.springOn && !root.stripSnap
        NumberAnimation { duration: Config.anim.contentDuration; easing.type: Easing.OutCubic }
    }

    function syncStrip() {
        if (stripLayer.alpha === 0) {
            stripSnap = true
            stripIndex = ctl.currentIndex
            stripSnap = false
        } else if (!expanded && !Notifs.current && !osdVisible) stripIndex = ctl.currentIndex
    }
    Connections {
        target: ctl
        function onCurrentIndexChanged() { root.syncStrip() }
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

    // ---------- expandido ----------
    property bool expanded: false
    property string expandedName: ""

    function canExpand(name) { return root.expandedComponents[name] !== undefined }
    function expand(name) {
        if (!canExpand(name)) { console.log("sin vista expandida:", name); return }
        if (root.dragging) mouse.finishDrag(false)
        expandedName = name
        expanded = true
        ctl.goToName(name)                // después: así la tira ya no se mueve
        ;(view ?? capsule).forceActiveFocus()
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
    onOverlayChanged: syncStrip()

    readonly property var viewNames: Object.keys(expandedComponents)
    readonly property var view: { viewsRevision; return views.itemAt(viewNames.indexOf(expandedName))?.item ?? null }
    property int viewsRevision: 0           // dependencia: la vista se carga después de pedirla

    // ---------- tamaño: un solo destino, un resorte por dimensión ----------
    readonly property real targetWidth:
        overlay === "expanded" && view ? view.implicitWidth + Config.center.padding * 2
        : overlay === "notification" ? Config.notifs.width
        : overlay === "osd" ? Config.osd.width
        : dragging ? widthAt(pos)
        : sectionWidth(ctl.currentIndex)
    readonly property real targetHeight:
        overlay === "expanded" && view ? view.implicitHeight + Config.center.padding * 2
        : overlay === "notification" && popup ? popup.targetHeight
        : Config.island.height

    Spring { id: widthSpring; target: root.targetWidth; follow: !root.springOn || !root.settled }
    Spring { id: heightSpring; target: root.targetHeight; follow: !root.settled }

    // al arrancar, los anchos llegan poco a poco: sin animar hasta que se asienten
    property bool settled: false
    Timer { running: true; interval: 300; onTriggered: root.settled = true }

    // dos popups: al llegar otra notificación, una sale mientras la otra entra
    property int popupSlot: 0
    readonly property var popup: popups.count > popupSlot ? popups.itemAt(popupSlot).card : null
    Connections {
        target: Notifs
        function onShownChanged() {
            const next = 1 - root.popupSlot
            popups.itemAt(next).info = Notifs.shown
            root.popupSlot = next
        }
    }

    // ---------- popups de notificación: ir a su sección; al terminar, volver a la hora ----------
    Timer {
        id: popupTimer
        interval: Config.notifs.timeout
        onTriggered: Notifs.finishCurrent()
    }
    function armPopupTimer() {
        if (Notifs.current && !Notifs.currentIsCritical && !popup?.hovered) popupTimer.restart()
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
        target: root.view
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
        // ancho par y alto entero: la cápsula y su blur caen siempre en el mismo píxel
        width: Math.round(widthSpring.value / 2) * 2
        height: Math.round(heightSpring.value)
        topLeftRadius: Config.island.topLeftRadius
        topRightRadius: Config.island.topRightRadius
        bottomLeftRadius: Config.island.bottomLeftRadius
        bottomRightRadius: Config.island.bottomRightRadius
        color: Colors.background
        border.width: Config.island.borderWidth
        border.color: Colors.border
        clip: true

        // Esc cierra; las teclas que la vista expandida no usa suben hasta aquí
        Keys.onEscapePressed: root.collapse()

        // la tira y el OSD van en la franja de arriba, donde está la isla compacta: no bajan al crecer
        FadeLayer {
            id: stripLayer
            width: parent.width
            height: Config.island.height
            shown: root.overlay === ""
            alpha: 1
            onAlphaChanged: if (alpha === 0) root.syncStrip()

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
                    y: (stripLayer.height - height) / 2
                    x: (capsule.width - width) / 2 + offset * ((capsule.width + width) / 2 + 8)
                    opacity: Math.max(0, 1 - Math.abs(offset))
                    visible: Math.abs(offset) < 1
                }
            }
        }

        FadeLayer {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Config.osd.width - Config.island.padding * 2
            height: Config.island.height
            shown: root.overlay === "osd"

            OsdVolume { anchors.centerIn: parent; width: parent.width }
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
        Repeater {
            id: popups
            model: 2

            delegate: FadeLayer {
                required property int index
                property alias info: popupCard.info
                readonly property alias card: popupCard

                anchors.top: parent.top
                anchors.topMargin: Config.notifs.padding
                anchors.horizontalCenter: parent.horizontalCenter
                width: popupCard.width
                height: popupCard.height
                shown: root.overlay === "notification" && root.popupSlot === index

                NotificationPopup {
                    id: popupCard
                    width: Config.notifs.width - Config.notifs.padding * 2
                    height: implicitHeight
                    onHoveredChanged: root.armPopupTimer()
                }
            }
        }

        // una por vista: al pasar de una a otra, la anterior sigue viva hasta que termina de salir
        Repeater {
            id: views
            model: root.viewNames

            delegate: FadeLayer {
                id: slot
                required property string modelData
                readonly property alias item: loader.item

                anchors.top: parent.top
                anchors.topMargin: Config.center.padding
                anchors.horizontalCenter: parent.horizontalCenter
                width: loader.width
                height: loader.height
                shown: root.overlay === "expanded" && root.expandedName === modelData

                Loader {
                    id: loader
                    active: slot.alive
                    sourceComponent: root.expandedComponents[slot.modelData]
                    onLoaded: root.viewsRevision++
                }
            }
        }
    }
}
