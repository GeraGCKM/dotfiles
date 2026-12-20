import QtQuick
import qs.config

// Texto que, al cambiar, sube y se desvanece mientras el nuevo entra desde abajo.
// El contenedor debe recortar (clip) para que no se salga.
Item {
    id: root

    property string text: ""
    property color color: "#ffffff"
    property int pixelSize: Config.font.size
    property int weight: Config.font.weight
    property real maxWidth: -1          // > 0: recorta con "…"
    property int duration: Config.anim.textDuration
    property real shift: 8              // px que sube/baja

    property string current: ""
    property string previous: ""
    property real progress: 1
    property bool ready: false

    implicitWidth: cur.width
    implicitHeight: cur.implicitHeight

    Component.onCompleted: { current = text; ready = true }

    onTextChanged: {
        if (!ready || text === current) return
        previous = current
        current = text
        anim.restart()
    }

    NumberAnimation {
        id: anim
        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.duration
        easing.type: Easing.OutCubic
        onFinished: root.previous = ""
    }

    Text {
        visible: root.previous !== ""
        y: -root.shift * root.progress
        width: root.maxWidth > 0 ? Math.min(implicitWidth, root.maxWidth) : implicitWidth
        text: root.previous
        textFormat: Text.PlainText
        elide: Text.ElideRight
        opacity: 1 - root.progress
        color: root.color
        font.family: Config.font.family
        font.pixelSize: root.pixelSize
        font.weight: root.weight
    }

    Text {
        id: cur
        y: root.previous !== "" ? root.shift * (1 - root.progress) : 0
        width: root.maxWidth > 0 ? Math.min(implicitWidth, root.maxWidth) : implicitWidth
        text: root.current
        textFormat: Text.PlainText
        elide: Text.ElideRight
        opacity: root.previous !== "" ? root.progress : 1
        color: root.color
        font.family: Config.font.family
        font.pixelSize: root.pixelSize
        font.weight: root.weight
    }
}
