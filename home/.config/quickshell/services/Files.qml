pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Archivos y carpetas para el launcher: busca por nombre con `fd` en Config.launcher.folders.
// Cada búsqueda es su propio proceso: la anterior se cancela y lo que alcance a decir se ignora.
Singleton {
    id: root

    property var results: []           // [{ path, name, dir, folder }]
    readonly property bool busy: delay.running || job !== null

    property string text: ""
    property var job: null

    readonly property string home: Quickshell.env("HOME")
    readonly property var roots: Config.launcher.folders.map(f => f.replace(/^~/, home))

    function plain(s) { return s.toLowerCase().normalize("NFC") }
    function wordsOf(s) { return s.trim().split(/\s+/).filter(w => w !== "") }

    function search(newText) {
        text = newText.trim()
        cancel()
        if (text.length < Config.launcher.fileMinChars) { results = []; return }
        // mientras llega lo nuevo, lo que ya había y todavía coincide
        const words = wordsOf(plain(text))
        results = results.filter(f => words.every(w => plain(f.name).includes(w)))
        delay.restart()
    }
    function clear() { text = ""; cancel(); results = [] }

    function cancel() {
        delay.stop()
        if (!job) return
        const old = job
        job = null                     // desde aquí su salida ya no cuenta
        old.running = false
    }

    Timer {
        id: delay
        interval: Config.launcher.fileDelay
        onTriggered: {
            const words = root.wordsOf(root.text)
            // -F y "--": el texto va literal, nunca como regex ni como opción
            root.job = jobComponent.createObject(root, {
                command: ["fd", "--color=never", "--absolute-path", "--ignore-case", "--fixed-strings",
                          "--max-results=" + Config.launcher.fileScan]
                    .concat(words.slice(1).map(w => "--and=" + w), ["--", words[0]], root.roots)
            })
            root.job.running = true
        }
    }

    Component {
        id: jobComponent
        Process {
            id: proc
            stdout: StdioCollector { id: out }
            stderr: StdioCollector {}     // las carpetas que no existen: fd avisa y sigue con las demás
            onExited: {
                if (root.job === proc) {
                    root.results = root.rank(out.text)
                    root.job = null
                }
                proc.destroy()
            }
        }
    }

    // primero los que empiezan igual, luego inicio de palabra; a igualdad, los menos hondos
    function rank(output) {
        const first = plain(wordsOf(text)[0] ?? "")
        const found = []
        for (const line of output.split("\n")) {
            if (line === "") continue
            const folder = line.endsWith("/")          // así marca fd las carpetas
            const path = folder ? line.slice(0, -1) : line
            const cut = path.lastIndexOf("/")
            const name = path.slice(cut + 1)
            const dir = path.slice(0, cut)
            const at = plain(name).indexOf(first)
            found.push({
                path: path, name: name, folder: folder,
                dir: dir.startsWith(home) ? "~" + dir.slice(home.length) : dir,
                score: at === 0 ? 0 : at > 0 && /[\s\-_.(]/.test(name[at - 1]) ? 1 : 2,
                depth: path.split("/").length
            })
        }
        found.sort((a, b) => a.score - b.score || a.depth - b.depth || a.name.length - b.name.length
                             || a.path.localeCompare(b.path))
        return found.slice(0, Config.launcher.maxFiles)
    }

    readonly property var kinds: ({
        "image-x-generic": ["png", "jpg", "jpeg", "webp", "gif", "svg", "avif", "kra", "psd"],
        "video-x-generic": ["mp4", "webm", "mkv", "mov", "avi"],
        "audio-x-generic": ["mp3", "flac", "ogg", "opus", "wav", "m4a"],
        "application-pdf": ["pdf"],
        "package-x-generic": ["zip", "7z", "rar", "gz", "xz", "zst", "tar", "iso"]
    })
    function iconOf(file) {
        const ext = file.name.split(".").pop().toLowerCase()
        const kind = file.folder ? "folder"
            : Object.keys(kinds).find(k => kinds[k].includes(ext)) ?? "text-x-generic"
        return Quickshell.iconPath(kind, "text-x-generic")
    }

    function open(file) { Apps.runDetached(["xdg-open", file.path], home) }
}
