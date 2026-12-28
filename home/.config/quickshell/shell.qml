//@ pragma Env QT_LOGGING_RULES=qt.qpa.services.warning=false
//@ pragma IconTheme Papirus-Dark
import Quickshell
import qs.island
import qs.launcher
import qs.services
import qs.session

ShellRoot {
    Island { id: island }
    ClickCatcher { island: island }
    Launcher {}
    IdleDim {}
    WallpaperPause {}
}
