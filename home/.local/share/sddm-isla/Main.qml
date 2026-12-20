import QtQuick
import QtQuick.Window
import QtQuick.Controls
import SddmComponents 2.0 as SDDM

// Tema "isla" para SDDM (Qt6). Estructura como sddm-astronaut-theme:
// ComboBox sobre userModel/sessionModel con lastIndex, TextField para la contraseña,
// TextConstants de SddmComponents. Estética de la isla: negro, blanco, recto.
// Una ventana por monitor: este archivo se carga en cada una.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "black"

    SDDM.TextConstants { id: textConstants }

    // ---------- config (theme.conf) ----------
    readonly property string fontFamily: config.font || "BlexMono Nerd Font"
    readonly property var locale: Qt.locale(config.locale || "es_MX")
    readonly property int radius: Number(config.radius || 0)
    readonly property int borderWidth: Number(config.borderWidth || 0)
    readonly property color fg: "#ffffff"
    readonly property color fgDim: "#99ffffff"
    readonly property color fgFaint: "#40ffffff"
    readonly property color surface: "#b3000000"
    readonly property color surfaceFailed: "#40ffffff"
    readonly property color border: "#29ffffff"

    // ---------- en qué pantalla va el login ----------
    // la de config.screen si existe; si no, la primaria que diga SDDM
    readonly property bool isMain: {
        const want = config.screen || ""
        const screens = Qt.application.screens
        let found = false
        for (let i = 0; i < screens.length; i++)
            if (screens[i].name === want) found = true
        console.log("isla: pantalla", JSON.stringify(Screen.name), "x", Screen.virtualX, "buscada", want, "encontrada", found)
        if (want !== "" && found) return Screen.name === want
        // sin nombre (weston puede no darlo): por posición, según fallbackSide
        const side = config.fallbackSide || "primary"
        if ((side === "right" || side === "left") && screens.length > 0) {
            let best = screens[0]
            for (let i = 1; i < screens.length; i++)
                if (side === "right" ? screens[i].virtualX > best.virtualX
                                     : screens[i].virtualX < best.virtualX) best = screens[i]
            return Screen.virtualX === best.virtualX
        }
        return typeof primaryScreen === "undefined" ? true : primaryScreen
    }
    // también donde esté el teclado: nunca escribir a ciegas
    readonly property bool showLogin: isMain || Window.active

    // ---------- usuario (como astronaut: ComboBox sobre userModel con lastIndex) ----------
    ComboBox {
        id: userBox
        visible: false
        model: userModel
        textRole: "name"
        currentIndex: model.lastIndex
    }
    readonly property string userName: config.user || userBox.currentText

    // ---------- sesión (ComboBox sobre sessionModel con lastIndex; se muestra como texto) ----------
    ComboBox {
        id: sessionBox
        visible: false
        model: sessionModel
        textRole: "name"
        valueRole: "file"
        currentIndex: model.lastIndex
        onCountChanged: Qt.callLater(root.skipHiddenSession)
    }

    readonly property var hidden: String(config.hiddenSessions || "")
        .split(",").map(s => s.trim()).filter(s => s !== "")
    function isHidden(i) {
        const f = String(sessionBox.valueAt(i) || "")
        return hidden.some(h => f === h || f.endsWith("/" + h))
    }
    readonly property int visibleSessions: {
        let c = 0
        for (let i = 0; i < sessionBox.count; i++) if (!isHidden(i)) c++
        return c
    }
    // siguiente/anterior sesión visible
    function cycleSession(d) {
        const n = sessionBox.count
        if (n === 0) return
        let i = sessionBox.currentIndex
        for (let k = 0; k < n; k++) {
            i = (i + d + n) % n
            if (!isHidden(i)) { sessionBox.currentIndex = i; return }
        }
    }
    // si la recordada es una oculta, pasar a la siguiente visible
    function skipHiddenSession() {
        if (sessionBox.count > 0 && isHidden(sessionBox.currentIndex)) cycleSession(1)
    }

    // ---------- login ----------
    property bool busy: false
    property bool failed: false
    property string message: ""

    function login() {
        if (busy) return
        if (userName === "") { message = "no hay usuario"; return }
        if (password.text === "") return
        busy = true
        message = ""
        busyGuard.restart()
        console.log("isla: login como", userName, "en", sessionBox.currentIndex, sessionBox.currentText)
        sddm.login(userName, password.text, sessionBox.currentIndex)
    }

    // en --test-mode login no responde: no quedarse "ocupado" para siempre
    Timer {
        id: busyGuard
        interval: 8000
        onTriggered: root.busy = false
    }

    Connections {
        target: sddm
        function onLoginSucceeded() {
            root.message = ""
            veilOut.start()                 // irse a negro antes de que arranque la sesión
        }
        function onLoginFailed() {
            busyGuard.stop()
            root.busy = false
            root.failed = true
            root.message = config.textLoginFailed || textConstants.loginFailed
            password.text = ""
            shake.restart()
        }
        function onInformationMessage(m) { root.message = m }
    }

    // ---------- fondo ----------
    Image {
        anchors.fill: parent
        source: config.background ? Qt.resolvedUrl(config.background) : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
    }
    Rectangle {
        anchors.fill: parent
        color: "#59000000"
    }

    // clic en cualquier parte: el teclado vuelve a la contraseña
    MouseArea {
        anchors.fill: parent
        onClicked: password.forceActiveFocus()
    }

    // ---------- hora ----------
    property date now: new Date()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: root.showLogin ? -120 : 0
        spacing: 4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: 96
            renderType: Text.QtRendering
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.toLocaleDateString(root.locale, "dddd d 'de' MMMM")
            color: root.fgDim
            font.family: root.fontFamily
            font.pixelSize: 18
            renderType: Text.QtRendering
        }
    }

    // ---------- login ----------
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 60
        spacing: 12
        visible: root.showLogin

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.userName
            color: root.fgDim
            font.family: root.fontFamily
            font.pixelSize: 15
            renderType: Text.QtRendering
        }

        TextField {
            id: password
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: 44
            horizontalAlignment: TextInput.AlignHCenter
            echoMode: TextInput.Password
            passwordCharacter: "•"
            readOnly: root.busy
            focus: true
            placeholderText: root.busy ? "entrando…" : (config.textPassword || textConstants.password)
            placeholderTextColor: root.fgFaint
            color: root.busy ? root.fgDim : root.fg
            selectionColor: root.fg
            selectedTextColor: "#000000"
            font.family: root.fontFamily
            font.pixelSize: 18
            font.letterSpacing: 2
            renderType: Text.QtRendering

            property real shakeX: 0
            transform: Translate { x: password.shakeX }

            background: Rectangle {
                radius: root.radius
                color: root.failed ? root.surfaceFailed : root.surface
                border.width: root.borderWidth
                border.color: root.border
                Behavior on color { ColorAnimation { duration: 150 } }
            }

            onTextChanged: if (text !== "") { root.failed = false; root.message = "" }
            onAccepted: root.login()
            Keys.onUpPressed: root.cycleSession(-1)
            Keys.onDownPressed: root.cycleSession(1)

            SequentialAnimation {
                id: shake
                NumberAnimation { target: password; property: "shakeX"; to: -14; duration: 45; easing.type: Easing.OutQuad }
                NumberAnimation { target: password; property: "shakeX"; to: 12; duration: 70; easing.type: Easing.InOutQuad }
                NumberAnimation { target: password; property: "shakeX"; to: -8; duration: 60; easing.type: Easing.InOutQuad }
                NumberAnimation { target: password; property: "shakeX"; to: 4; duration: 50; easing.type: Easing.InOutQuad }
                NumberAnimation { target: password; property: "shakeX"; to: 0; duration: 60; easing.type: Easing.OutQuad }
            }
        }

        // error / Bloq Mayús (alto fijo: no mueve lo de abajo)
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 18
            readonly property bool caps: typeof keyboard !== "undefined" && keyboard.capsLock
            text: root.message !== "" ? root.message
                : caps ? (config.textCapsLock || textConstants.capslockWarning) : ""
            color: root.message !== "" ? root.fg : root.fgDim
            font.family: root.fontFamily
            font.pixelSize: 13
            font.bold: root.message !== ""
            renderType: Text.QtRendering
        }

        // sesión: clic o ↑/↓ en la contraseña para cambiar
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: sessionBox.count > 0
            text: "󰍹  " + sessionBox.currentText + (root.visibleSessions > 1 ? "  ↕" : "")
            color: sessionMouse.containsMouse ? root.fg : root.fgDim
            font.family: root.fontFamily
            font.pixelSize: 14
            renderType: Text.QtRendering

            MouseArea {
                id: sessionMouse
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                onClicked: { root.cycleSession(1); password.forceActiveFocus() }
            }
        }
    }

    // ---------- energía ----------
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 20
        visible: root.showLogin

        Repeater {
            model: [
                { icon: "󰤄", ok: sddm.canSuspend,  action: () => sddm.suspend() },
                { icon: "󰜉", ok: sddm.canReboot,   action: () => sddm.reboot() },
                { icon: "󰐥", ok: sddm.canPowerOff, action: () => sddm.powerOff() }
            ]
            delegate: Text {
                required property var modelData
                visible: modelData.ok
                text: modelData.icon
                color: btn.containsMouse ? root.fg : root.fgDim
                scale: btn.pressed ? 0.88 : btn.containsMouse ? 1.15 : 1
                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                font.family: root.fontFamily
                font.pixelSize: 22
                renderType: Text.QtRendering

                MouseArea {
                    id: btn
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    onClicked: parent.modelData.action()
                }
            }
        }
    }

    // ---------- velo negro: aparecer desde negro, irse a negro al entrar ----------
    // encima de todo; no tiene MouseArea, así que no bloquea clics
    Rectangle {
        id: veil
        anchors.fill: parent
        color: "black"
        opacity: 1
    }
    NumberAnimation {
        id: veilIn
        target: veil
        property: "opacity"
        to: 0
        duration: 500
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: veilOut
        target: veil
        property: "opacity"
        to: 1
        duration: 250
        easing.type: Easing.InCubic
    }

    Component.onCompleted: {
        veilIn.start()
        password.forceActiveFocus()
        Qt.callLater(root.skipHiddenSession)
    }
}
