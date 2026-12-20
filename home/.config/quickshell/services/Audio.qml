pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

// Única fuente de volumen/mute: el sink por defecto de PipeWire.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: Pipewire.ready && !!sink && !!sink.audio
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false

    // se emite solo cuando el volumen o el mute cambian de verdad (no al arrancar ni al cambiar de sink)
    signal adjusted()

    function setVolume(v) {
        if (!ready) return
        const clamped = Math.max(0, Math.min(Config.osd.maxVolume, v))
        sink.audio.volume = Math.round(clamped * 100) / 100
    }
    function adjust(delta) { setVolume(volume + delta) }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted }

    // necesario para que PipeWire entregue volumen/mute del nodo
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    // tras arrancar o cambiar de sink, esperar a que los valores se asienten
    property bool settled: false
    onSinkChanged: { settled = false; settleTimer.restart() }
    Timer {
        id: settleTimer
        interval: 500
        running: true
        onTriggered: root.settled = true
    }

    Connections {
        target: root.ready ? root.sink.audio : null
        ignoreUnknownSignals: true
        function onVolumeChanged() { if (root.settled) root.adjusted() }
        function onMutedChanged() { if (root.settled) root.adjusted() }
    }
}
