import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.components

// puntos de workspaces + "viernes 18 de diciembre · 14:36"
Row {
    id: root
    spacing: Config.workspaces.gapToClock

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property var locale: Qt.locale(Config.clock.locale)

    WorkspaceDots {
        id: dots
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter

        AnimatedText {
            text: clock.date.toLocaleDateString(root.locale, Config.clock.dateFormat)
            color: Colors.foregroundDim
        }
        Text {
            text: Config.clock.separator
            color: Colors.foregroundFaint
            font.family: Config.font.family
            font.pixelSize: Config.font.size
        }
        AnimatedText {
            text: Qt.formatTime(clock.date, Config.clock.timeFormat)
            color: Colors.foreground
        }
    }

    function handleClick(x, y) {
        const p = mapToItem(dots, x, y)
        return dots.handleClick(p.x, p.y)
    }
}
