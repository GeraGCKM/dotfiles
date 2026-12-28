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
        readonly property int radius: 0          // esquinas de la isla y de todo lo de adentro (0 = recto)
        readonly property int borderWidth: 0     // borde de la isla (0 = sin borde)
        readonly property int canvasWidth: 600   // lienzo transparente de la ventana
        readonly property int canvasHeight: 170  // cabe el popup más alto + rebote
        readonly property int expandedCanvasHeight: 500  // mientras algo está expandido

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
        readonly property int radius: 0          // esquinas del launcher (0 = recto)
        readonly property int borderWidth: 0     // borde del launcher (0 = sin borde)
        readonly property int maxResults: 8
        readonly property int rowHeight: 40
        readonly property int iconSize: 28
        readonly property real topRatio: 0.22    // la caja empieza a 22% de la altura
    }

    readonly property QtObject wallpapers: QtObject {
        // una pestaña del selector por carpeta; para agregar otra, basta otra línea
        readonly property var sources: [
            { id: "imagenes", label: "Imágenes", dir: "~/Pictures/wallpapers", types: ["png", "jpg", "jpeg", "webp"] },
            { id: "animados", label: "Animados", dir: "~/Videos/wallpapers",   types: ["mp4", "webm", "mkv", "gif"] }
        ]
        readonly property string thumbSize: "384x216"   // miniaturas en caché
        readonly property int thumbWidth: 192
        readonly property int thumbHeight: 108
        readonly property int spacing: 10
        readonly property int minWidth: 380             // para que quepan las pestañas
        readonly property int maxWidth: 1100            // ancho máximo de la tira
        // apps (app-id) que pausan el fondo animado aunque no estén en pantalla completa
        readonly property var pauseApps: [/^steam_app_/, /^gamescope$/, /^fortniteclient-win64-shipping\.exe$/]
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
        readonly property real spring: 4.5       // más alto = más rápido
        readonly property real damping: 0.32     // más bajo = más rebote
        readonly property real mass: 1.0
        readonly property int contentDuration: 260   // ms: contenido que se desliza entre secciones
        readonly property int textDuration: 260      // ms: texto que cambia (sube y entra el nuevo)
        readonly property int colorDuration: 600     // ms: colores al cambiar de wallpaper
    }

    readonly property QtObject font: QtObject {
        readonly property string family: "Mononoki Nerd Font"
        readonly property int size: 12
        readonly property int weight: Font.Medium
    }
}
