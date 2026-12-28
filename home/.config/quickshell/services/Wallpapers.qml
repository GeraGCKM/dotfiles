pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.config

// Wallpapers: lista de cada carpeta, miniaturas en caché, el actual, y aplicar (vía `wall`).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string thumbDir: home + "/.cache/quickshell/thumbs"
    readonly property string statePath: home + "/.local/state/quickshell/wallpaper"

    readonly property var sources: Config.wallpapers.sources
    property var files: ({})           // id de la carpeta -> rutas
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

    function dirOf(source) { return source.dir.replace(/^~/, home) }
    function filesOf(id) { return files[id] ?? [] }
    // carpeta donde está el actual (la primera si no está en ninguna)
    function currentSource() {
        return Math.max(0, sources.findIndex(s => filesOf(s.id).includes(current)))
    }

    // las carpetas tienen que existir antes: con una que no existe, FolderListModel lista otra
    property bool dirsReady: false
    Process {
        running: true
        command: ["mkdir", "-p", "--"].concat(root.sources.map(s => root.dirOf(s)))
        onExited: root.dirsReady = true
    }

    Instantiator {
        model: root.dirsReady ? root.sources : []
        delegate: FolderListModel {
            id: folderModel
            required property var modelData
            folder: "file://" + root.dirOf(modelData)
            nameFilters: modelData.types.map(t => "*." + t)
            caseSensitive: false
            showDirs: false
            sortField: FolderListModel.Name
            onCountChanged: root.refresh(folderModel)
            onStatusChanged: root.refresh(folderModel)
        }
    }

    function refresh(model) {
        if (model.status !== FolderListModel.Ready) return
        const dir = dirOf(model.modelData) + "/"
        const list = []
        for (let i = 0; i < model.count; i++) {
            const path = model.get(i, "filePath")
            if (path.startsWith(dir)) list.push(path)
        }
        files = Object.assign({}, files, { [model.modelData.id]: list })
        ensureThumbs()
    }

    // la consulta ?r= no afecta al archivo local, pero obliga a recargar la imagen
    function thumbFor(path) {
        const id = sources.find(s => path.startsWith(dirOf(s) + "/"))?.id ?? ""
        return "file://" + thumbDir + "/" + id + "/" + encodeURIComponent(path.split("/").pop()) + ".jpg?r=" + thumbsRevision
    }

    // genera solo las miniaturas que faltan o están viejas (de un video, un cuadro)
    Process {
        id: thumbs
        command: ["sh", "-c", `
            size="$1"; w="\${size%x*}"; h="\${size#*x}"; shift
            while [ "$#" -ge 2 ]; do
                dir="$1"; out="$2"; shift 2
                mkdir -p "$out"
                for f in "$dir"/*; do
                    [ -f "$f" ] || continue
                    t="$out/\${f##*/}.jpg"
                    [ -f "$t" ] && [ "$t" -nt "$f" ] && continue
                    case "$(file -Lb --mime-type -- "$f")" in    # lo que no es imagen ni video se ignora
                        image/gif|video/*)
                            for s in 1 0; do
                                ffmpeg -nostdin -v quiet -y -ss "$s" -i "$f" -frames:v 1 -q:v 3 \
                                    -vf "scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h" "$t"
                                [ -s "$t" ] && break
                            done ;;
                        image/*)
                            magick "$f[0]" -thumbnail "$size^" -gravity center -extent "$size" -quality 85 "$t" ;;
                    esac
                done
            done`,
            "sh", Config.wallpapers.thumbSize]
            .concat(...root.sources.map(s => [root.dirOf(s), root.thumbDir + "/" + s.id]))
        onExited: root.thumbsRevision++
    }

    function ensureThumbs() { if (!thumbs.running) thumbs.running = true }

    function apply(path) {
        Quickshell.execDetached([home + "/.local/bin/wall", path])
    }
}
