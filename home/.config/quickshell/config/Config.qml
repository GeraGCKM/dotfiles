pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // ---------- estilo general ----------
    readonly property QtObject style: QtObject {
        // negro de la isla y el launcher: 0 = solo blur, 1 = negro sólido
        readonly property real backgroundOpacity: 0.7
        // cuánto color del wallpaper toma cada cosa (en blanco y negro no se usan)
        readonly property real backgroundTint: 0.07   // el negro
        readonly property real foregroundTint: 0.06   // el texto
    }

    readonly property QtObject island: QtObject {
        readonly property string screen: "DP-2"
        readonly property int margin: 0          // distancia al borde de arriba (0 = pegada)
        readonly property int height: 22         // alto en reposo
        readonly property int padding: 10        // espacio interno a los lados
        readonly property int radius: 0          // esquinas de lo de adentro: tarjetas, miniaturas (0 = recto)
        // esquinas de la isla, una por una (0 = recta); valen para todos sus menús. Máximo: mitad de `height`
        readonly property int topLeftRadius: 0
        readonly property int topRightRadius: 0
        readonly property int bottomLeftRadius: 9
        readonly property int bottomRightRadius: 9
        readonly property int borderWidth: 0     // borde de la isla (0 = sin borde)
        readonly property int canvasWidth: 600   // lienzo transparente de la ventana (mínimo)
        readonly property int canvasHeight: 500  // cabe la vista expandida más alta

        // secciones, de izquierda a derecha; "home" es a la que siempre regresa
        readonly property var sections: ["music", "clock", "notifications", "wallpapers", "session"]
        readonly property string home: "clock"

        // gesto
        readonly property int swipeDistance: 120     // px de arrastre = 1 sección
        readonly property real swipeThreshold: 0.56  // fracción del camino para pasar a la siguiente al soltar
        readonly property real edgeResistance: 0.3   // resistencia al pasar de la primera/última

        readonly property int returnDelay: 3000      // ms sin mouse antes de volver a "home"
    }

    readonly property QtObject clock: QtObject {
        readonly property string locale: "es_MX"
        readonly property string dateFormat: "dddd d 'de' MMMM"
        readonly property string timeFormat: "HH:mm"
        readonly property string separator: "  ·  "
    }

    readonly property QtObject workspaces: QtObject {
        readonly property int size: 5           // diámetro del punto
        readonly property int activeWidth: 14   // largo de la píldora activa
        readonly property int spacing: 4
        readonly property int gapToClock: 12    // espacio entre puntos y fecha
    }

    readonly property QtObject osd: QtObject {
        readonly property int width: 248        // ancho de la cápsula con el OSD
        readonly property int timeout: 1250     // ms visible tras el último cambio
        readonly property real step: 0.05       // paso de la rueda del mouse
        readonly property real maxVolume: 1.0   // tope al subir desde la isla
        readonly property int barHeight: 4
        readonly property int barDuration: 120  // ms de la animación de la barra
    }

    readonly property QtObject notifs: QtObject {
        readonly property int width: 380        // ancho de la tarjeta
        readonly property int padding: 12
        readonly property int minHeight: 56
        readonly property int maxHeight: 140
        readonly property int iconSize: 36
        readonly property int bodyLines: 2
        readonly property int actionHeight: 24
        readonly property int timeout: 4200     // ms del popup (las críticas no se cierran solas)
    }

    readonly property QtObject center: QtObject {
        readonly property int width: 410        // ancho del centro de notificaciones
        readonly property int maxHeight: 440    // con scroll si no cabe
        readonly property int padding: 16       // también es el padding de toda vista expandida
        readonly property int itemPadding: 10
        readonly property int itemSpacing: 8
        readonly property int iconSize: 28
        readonly property int bodyLines: 3
    }

    readonly property QtObject music: QtObject {
        readonly property int width: 410            // ancho del reproductor expandido
        readonly property int coverSize: 96
        readonly property int compactCover: 14      // portada en la sección compacta
        readonly property int compactTitleWidth: 180
    }

    readonly property QtObject overview: QtObject {
        readonly property int cardWidth: 104
        readonly property int cardHeight: 72
        readonly property int spacing: 8
        readonly property int maxWidth: 560     // cabe en el lienzo (600) con el padding
        readonly property int iconSize: 22
    }

    readonly property QtObject launcher: QtObject {
        readonly property int width: 560
        readonly property int padding: 12
        readonly property int radius: 9          // esquinas del launcher (0 = recto)
        readonly property int borderWidth: 1     // borde del launcher (0 = sin borde)
        readonly property int maxResults: 8      // filas a la vista (lo demás, con scroll)
        readonly property int rowHeight: 40
        readonly property int iconSize: 28
        readonly property int suggestDelay: 500  // ms sin escribir antes de mostrar las apps más usadas

        // profundidad
        readonly property real shadowOpacity: 0.4
        readonly property int shadowBlur: 36
        readonly property int shadowOffset: 8

        // movimiento: resortes (más alto = más rápido); damping 1 = sin rebote
        readonly property real enterSpeed: 28    // abrir y cerrar
        readonly property real enterScale: 0.96  // tamaño con el que entra y sale
        readonly property real heightSpeed: 28
        readonly property real selectionSpeed: 34
        readonly property real damping: 0.9
        readonly property int shrinkDelay: 100   // ms de calma antes de achicarse
        readonly property int rowDuration: 130   // ms: filas que cambian de lugar

        // archivos, debajo de las apps. Solo lo visible; un enlace a otra carpeta no se recorre
        // a menos que esté en la lista (como wallpapers). Las que no existan se ignoran.
        readonly property var folders: ["~/Documents", "~/Downloads", "~/Pictures", "~/Pictures/wallpapers",
                                        "~/Videos", "~/Projects"]
        readonly property int maxApps: 5         // apps al escribir, para que se vean los archivos
        readonly property int maxFiles: 8
        readonly property int fileMinChars: 2    // letras para empezar a buscar archivos
        readonly property int fileDelay: 40      // ms sin teclear antes de llamar a fd
        readonly property int fileScan: 500      // coincidencias que se comparan para elegir las mejores
    }

    readonly property QtObject wallpapers: QtObject {
        // una pestaña del selector por carpeta; para agregar otra, basta otra línea (`video`: se pausa cuando nadie lo ve)
        readonly property var sources: [
            { id: "imagenes", label: "Imágenes", dir: "~/Pictures/wallpapers", types: ["png", "jpg", "jpeg", "webp"] },
            { id: "animados", label: "Animados", dir: "~/Videos/wallpapers",   types: ["mp4", "webm", "mkv", "gif"], video: true }
        ]
        readonly property string thumbSize: "384x216"   // miniaturas en caché
        readonly property int thumbWidth: 192
        readonly property int thumbHeight: 108
        readonly property int spacing: 10
        // modos de color de matugen, en el orden en que los recorre el selector
        readonly property var colorModes: [
            { id: "tonal-spot",  label: "Tonal spot" },
            { id: "vibrant",     label: "Vibrant" },
            { id: "expressive",  label: "Expressive" },
            { id: "fruit-salad", label: "Fruit salad" },
            { id: "rainbow",     label: "Rainbow" },
            { id: "content",     label: "Content" },
            { id: "fidelity",    label: "Fidelity" },
            { id: "smart",       label: "Smart" },
            { id: "neutral",     label: "Neutral" },
            { id: "monochrome",  label: "Monochrome" }   // blanco y negro
        ]
        readonly property int minWidth: 380             // para que quepan las pestañas
        readonly property int maxWidth: 1100            // ancho máximo de la tira
        readonly property int pauseDelay: 1500          // ms de calma antes de pausar o reanudar
    }

    // menú de sesión (sección "session" de la isla)
    readonly property QtObject session: QtObject {
        readonly property int cardWidth: 84
        readonly property int cardHeight: 76
        readonly property int spacing: 8
        readonly property int iconSize: 22
        readonly property int confirmTimeout: 3000  // ms que espera la segunda activación
    }

    // atenuar antes de bloquear (lo dispara hypridle)
    readonly property QtObject idle: QtObject {
        readonly property real dimOpacity: 0.6  // qué tan oscuro
        readonly property int dimIn: 2500       // ms: entra lento (aviso de que se va a bloquear)
        readonly property int dimOut: 200       // ms: sale rápido al mover el mouse
    }

    // animación: resorte para la forma (con poco rebote), curva suave para el contenido
    readonly property QtObject anim: QtObject {
        // isla: tamaño (resorte) y cambio de contenido (fundido)
        readonly property real springSpeed: 18.5     // más alto = más rápido
        readonly property real springDamping: 0.88   // 1 = sin rebote; aquí casi no se nota
        readonly property int fadeIn: 200
        readonly property int fadeOut: 150
        readonly property int contentDuration: 260   // ms: contenido que se desliza entre secciones
        readonly property int textDuration: 260      // ms: texto que cambia (sube y entra el nuevo)
        readonly property int hover: 120             // ms: al pasar el mouse
        readonly property int colorDuration: 600     // ms: colores al cambiar de wallpaper
    }

    readonly property QtObject font: QtObject {
        readonly property string family: "monospace"   // se elige en fontconfig/fonts.conf
        readonly property int size: 12
        readonly property int weight: Font.Medium
    }
}
