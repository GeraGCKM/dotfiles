pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.config

// Wallpapers: lista de la carpeta, miniaturas en caché, el actual, y aplicar (vía `wall`).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string dir: Config.wallpapers.dir.replace(/^~/, home)
    readonly property string thumbDir: home + "/.cache/quickshell/thumbs"
    readonly property string statePath: home + "/.local/state/quickshell/wallpaper"

    property var files: []
    property int thumbsRevision: 0     // sube al terminar de generar: las miniaturas se recargan

    // el actual lo escribe `wall`
    readonly property string current: stateFile.text().trim()
    readonly property string currentName:
        current ? current.split("/").pop().replace(/\.[^.]+$/, "") : "Sin wallpaper"

    FileView {
        id: stateFile
        path: root.statePath
        watchChanges: true
        onFileChanged: reload()
    }

    FolderListModel {
        id: folder
        folder: "file://" + root.dir
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp"]
        caseSensitive: false
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: root.refresh()
        onStatusChanged: root.refresh()
    }

    function refresh() {
        if (folder.status !== FolderListModel.Ready) return
        const list = []
        for (let i = 0; i < folder.count; i++) list.push(folder.get(i, "filePath"))
        files = list
        ensureThumbs()
    }

    // la consulta ?r= no afecta al archivo local, pero obliga a recargar la imagen
    function thumbFor(path) {
        return "file://" + thumbDir + "/" + path.split("/").pop() + ".jpg?r=" + thumbsRevision
    }

    // genera solo las miniaturas que faltan o están viejas
    Process {
        id: thumbs
        command: ["sh", "-c", `
            dir="$1"; out="$2"; size="$3"
            mkdir -p "$out"
            for f in "$dir"/*; do
                case "$(printf %s "$f" | tr A-Z a-z)" in
                    *.png|*.jpg|*.jpeg|*.webp) ;;
                    *) continue ;;
                esac
                t="$out/$(basename "$f").jpg"
                [ -f "$t" ] && [ "$t" -nt "$f" ] && continue
                magick "$f[0]" -thumbnail "$size^" -gravity center -extent "$size" -quality 85 "$t"
            done`,
            "sh", root.dir, root.thumbDir, Config.wallpapers.thumbSize]
        onExited: root.thumbsRevision++
    }

    function ensureThumbs() { if (!thumbs.running) thumbs.running = true }

    function apply(path) {
        Quickshell.execDetached([home + "/.local/bin/wall", path])
    }
}
