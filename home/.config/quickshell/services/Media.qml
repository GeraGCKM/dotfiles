pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Reproductor activo (cualquiera por MPRIS) y controles.
Singleton {
    id: root

    readonly property var players: Array.from(Mpris.players.values)

    // el último que empezó a sonar; si desaparece, uno que suene o el primero
    property var lastActive: null
    readonly property var active: {
        const list = players
        if (lastActive && list.includes(lastActive)) return lastActive
        return list.find(p => p.isPlaying) ?? list[0] ?? null
    }

    readonly property bool hasPlayer: active !== null
    readonly property bool playing: hasPlayer && active.isPlaying
    readonly property string title: hasPlayer ? (active.trackTitle || "Sin título") : ""
    readonly property string artist: hasPlayer ? (active.trackArtist ?? "") : ""
    readonly property string artUrl: hasPlayer ? (active.trackArtUrl ?? "") : ""
    readonly property string identity: hasPlayer ? (active.identity ?? "") : ""

    // canción nueva (ya con metadatos completos)
    signal trackChanged()

    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { if (modelData.isPlaying) root.lastActive = modelData }
            function onPostTrackChanged() { if (modelData === root.active) announceTimer.restart() }
        }
    }

    // los reproductores mandan metadatos en partes: esperar y no repetir
    property string lastAnnounced: ""
    Timer {
        id: announceTimer
        interval: 400
        onTriggered: {
            if (!root.playing) return
            const key = root.title + "|" + root.artist
            if (key === root.lastAnnounced) return
            root.lastAnnounced = key
            root.trackChanged()
        }
    }

    // ---------- controles ----------
    function togglePlaying() { if (hasPlayer && active.canTogglePlaying) active.togglePlaying() }
    function next() { if (hasPlayer && active.canGoNext) active.next() }
    function previous() { if (hasPlayer && active.canGoPrevious) active.previous() }

    readonly property bool canSeek: hasPlayer && active.canSeek && active.positionSupported
    function seekTo(ratio) {
        if (!canSeek || active.length <= 0) return
        active.position = Math.max(0, Math.min(1, ratio)) * active.length
    }

    // cambiar al siguiente reproductor (si hay varios)
    function cycle() {
        if (players.length < 2) return
        const i = players.indexOf(active)
        lastActive = players[(i + 1) % players.length]
    }

    function formatTime(s) {
        if (!isFinite(s) || s < 0) s = 0
        s = Math.floor(s)
        const h = Math.floor(s / 3600)
        const m = Math.floor((s % 3600) / 60)
        const sec = String(s % 60).padStart(2, "0")
        return h > 0 ? `${h}:${String(m).padStart(2, "0")}:${sec}` : `${m}:${sec}`
    }
}
