pragma Singleton
import QtQuick
import Quickshell
import qs.config

// Paleta fija: negro, blanco y transparencias. Sin colores del wallpaper:
// el "color" es lo que se ve a través del negro con blur (cristal).
Singleton {
    readonly property color background: Qt.rgba(0, 0, 0, Config.style.backgroundOpacity)
    readonly property color foreground: "#ffffff"
    readonly property color foregroundDim: "#99ffffff"
    readonly property color foregroundFaint: "#40ffffff"

    // superficies dentro de la isla (tarjetas, filas, botones)
    readonly property color surface: "#0dffffff"        // 5 %
    readonly property color surfaceHover: "#14ffffff"   // 8 %
    readonly property color surfaceActive: "#1cffffff"  // 11 %
    readonly property color border: "#29ffffff"         // 16 %
}
