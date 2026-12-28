#!/usr/bin/env bash
# instalar.sh — restaura el escritorio en un CachyOS recién instalado.
# Se puede correr varias veces: lo que ya está, lo salta.
# Si un paquete ya no existe, pregunta qué hacer con ESE y sigue con los demás.
set -uo pipefail

D=$(cd "$(dirname "$0")" && pwd)
LOG="$D/instalar-$(date +%Y%m%d-%H%M).log"
exec > >(tee -a "$LOG") 2>&1
PEND="$HOME/.local/state/dotfiles/pendientes"   # lo que falta por instalar (lo lee dots)
resp="$HOME/.dotfiles-respaldo-$(date +%Y%m%d-%H%M)"
saltados=()

paso()  { printf '\n\033[1m== %s\033[0m\n' "$*"; }
aviso() { printf '\033[33m!! %s\033[0m\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "No lo corras como root (pide sudo solo)."; exit 1; }
command -v pacman >/dev/null || { echo "Esto es para Arch/CachyOS."; exit 1; }

# sudo una sola vez: se renueva mientras viva este script
sudo -v || exit 1
( while kill -0 $$ 2>/dev/null; do sudo -n -v; sleep 50; done ) >/dev/null 2>&1 &
vigia=$!
trap 'kill "$vigia" 2>/dev/null' EXIT

leer_lista() {     # $1 repo|aur: la lista más lo que quedó pendiente la vez anterior
    { cat "$D/paquetes/$1.txt"
      [ -f "$PEND" ] && awk -v t="$1" '$1 == t { print $2 }' "$PEND"
    } | grep -v -e '^#' -e '^$' | LC_ALL=C sort -u
}

instalado() {      # $1 nombre exacto
    local todos
    todos=$(pacman -Qq)
    grep -qxF -- "$1" <<<"$todos"
}

guardar_pendientes() {
    local p
    mkdir -p "${PEND%/*}"
    { for p in "${repo[@]}"; do instalado "$p" || echo "repo $p"; done
      for p in "${aur[@]}"; do instalado "$p" || echo "aur $p"; done
    } > "$PEND.tmp" && mv -f "$PEND.tmp" "$PEND"
}

instalar_uno() {   # $1 nombre, $2 repo|aur
    if [ "$2" = repo ]; then sudo pacman -S --needed --noconfirm "$1"
    else paru -S --needed --noconfirm --skipreview "$1"; fi
}

renombrar() {      # $1 viejo, $2 nuevo, $3 repo|aur
    local -n l=$3
    local i
    for i in "${!l[@]}"; do [ "${l[$i]}" = "$1" ] && l[i]=$2; done
    guardar_pendientes
}

resolver() {       # $1 nombre que no existe, $2 archivo de lista, $3 repo|aur
    local p=$1 lista=$2 tipo=$3 r nuevo
    aviso "No encontré '$p' ($tipo): quizá cambió de nombre o ya no existe."
    echo "Parecidos:"
    if [ "$tipo" = repo ]; then pacman -Ss "${p%%-*}" | head -20; else paru -Ssa "${p%%-*}" | head -20; fi
    while true; do
        read -rp "[n] nombre nuevo   [s] saltar este   [a] abortar todo > " r </dev/tty
        case $r in
            n) read -rp "Nombre nuevo: " nuevo </dev/tty
               [ -n "$nuevo" ] || continue
               if instalar_uno "$nuevo" "$tipo"; then
                   sed -i "s/^${p}\$/${nuevo}/" "$lista"
                   renombrar "$p" "$nuevo" "$tipo"
                   echo "-> '$p' cambiado por '$nuevo' en $(basename "$lista")"
                   return 0
               fi
               aviso "Tampoco se pudo instalar '$nuevo'." ;;
            s) saltados+=("$p ($tipo, saltado)"); return 0 ;;
            a) echo "Abortado."; exit 1 ;;
        esac
    done
}

# Todo lo que falta se anota ya como pendiente: si esto se corta, dots no lo borra de las listas.
mapfile -t repo < <(leer_lista repo)
mapfile -t aur < <(leer_lista aur)
guardar_pendientes

paso "Actualizando el sistema"
sudo pacman -Syu --noconfirm || { aviso "Falló la actualización del sistema; arréglalo y vuelve a correr esto."; exit 1; }

paso "Herramientas base"
sudo pacman -S --needed --noconfirm git stow paru github-cli || { aviso "No se pudieron instalar las herramientas base."; exit 1; }

paso "Paquetes de los repos"
disponibles=$(pacman -Slq | sort -u)
ok=()
for p in "${repo[@]}"; do
    instalado "$p" && continue   # ya instalado: no reinstalar ni bajar versión
    if grep -qxF "$p" <<<"$disponibles"; then ok+=("$p"); else resolver "$p" "$D/paquetes/repo.txt" repo; fi
done
if [ ${#ok[@]} -gt 0 ] && ! sudo pacman -S --needed --noconfirm "${ok[@]}"; then
    aviso "Falló la instalación en bloque; voy uno por uno."
    for p in "${ok[@]}"; do sudo pacman -S --needed --noconfirm "$p" || saltados+=("$p (repo, falló)"); done
fi

paso "Paquetes del AUR"
paru -Sua --noconfirm --skipreview || aviso "No se pudieron actualizar los del AUR."
for p in "${aur[@]}"; do
    instalado "$p" && continue
    if ! paru -Si --aur "$p" >/dev/null 2>&1; then resolver "$p" "$D/paquetes/aur.txt" aur; continue; fi
    instalar_uno "$p" aur || saltados+=("$p (aur, falló al compilar)")
done

# lo de las listas queda como instalado a mano (no como dependencia)
explicitos=()
for p in "${repo[@]}" "${aur[@]}"; do instalado "$p" && explicitos+=("$p"); done
if [ ${#explicitos[@]} -gt 0 ]; then
    sudo pacman -D --asexplicit "${explicitos[@]}" >/dev/null || aviso "No se pudieron marcar como explícitos."
fi
guardar_pendientes

paso "Claude Code"
# no viene de pacman: es el instalador oficial, en ~/.local/bin
if [ -x "$HOME/.local/bin/claude" ] || command -v claude >/dev/null; then echo "Ya está."
else curl -fsSL https://claude.ai/install.sh | bash || aviso "No se pudo instalar Claude Code."; fi

paso "Enlazando configs (lo que estorbe se respalda)"
# carpetas que NO se enlazan completas (otros programas escriben en ellas)
mkdir -p ~/.config/zed ~/.config/micro ~/.local/bin ~/.local/share/applications \
    ~/.local/share/nautilus/scripts
respaldar() {
    local rel=$1 dest="$HOME/$1"
    [ -e "$dest" ] || [ -L "$dest" ] || return 0
    [ "$(readlink -f "$dest")" = "$(readlink -f "$D/home/$rel")" ] && return 0
    mkdir -p "$resp/$(dirname "$rel")"; mv "$dest" "$resp/$rel"
    echo "respaldado: ~/$rel"
}
cd "$D/home"
shopt -s dotglob nullglob
for e in *; do case $e in .config|.local) ;; *) respaldar "$e" ;; esac; done
for e in .config/* .local/bin/* .local/share/*; do
    case $e in
        .config/zed|.config/micro|.local/share/applications|.local/share/nautilus)   # archivo por archivo
            while IFS= read -r u; do respaldar "$u"; done < <(find "$e" ! -type d) ;;
        *) respaldar "$e" ;;
    esac
done
shopt -u dotglob nullglob
cd "$D"
stow -R -d "$D" -t "$HOME" home || aviso "stow tuvo problemas: revisa arriba."

paso "Apps predeterminadas"
# ~/.config/mimeapps.list no va en el repo: las apps lo reescriben y romperían el enlace
xdg-mime default helium.desktop application/pdf image/png image/jpeg image/webp image/gif \
    image/avif image/bmp image/svg+xml x-scheme-handler/http x-scheme-handler/https text/html \
    application/xhtml+xml || aviso "No se pudo poner Helium para PDF, imágenes y enlaces."
xdg-mime default mpv.desktop video/mp4 video/webm video/x-matroska video/quicktime video/x-msvideo \
    audio/mpeg audio/flac audio/ogg audio/x-vorbis+ogg audio/x-opus+ogg audio/mp4 audio/x-m4a audio/aac \
    audio/x-wav audio/vnd.wave || aviso "No se pudo poner mpv para videos y audio."

paso "Nautilus"
ajustar=(gsettings set)
[ -n "${WAYLAND_DISPLAY:-}" ] || ajustar=(dbus-run-session -- "${ajustar[@]}")
while read -r esquema clave valor; do
    "${ajustar[@]}" "org.gnome.$esquema" "$clave" "$valor" </dev/null ||
        aviso "No se pudo ajustar $clave."
done <<'EOF'
nautilus.preferences default-folder-viewer list-view
nautilus.preferences thumbnail-limit 200
nautilus.list-view use-tree-view true
nautilus.list-view default-zoom-level medium
EOF

paso "Wallpapers"
w="$HOME/Pictures/wallpapers"
mkdir -p "$D/wallpapers" "$HOME/Pictures"
if [ "$(readlink -f "$w")" != "$(readlink -f "$D/wallpapers")" ]; then
    enlazar=1
    if [ -d "$w" ] && [ ! -L "$w" ]; then   # carpeta real: juntar sin sobrescribir
        cp -R --update=none "$w/." "$D/wallpapers/" || { enlazar=0; aviso "No se pudieron juntar; $w se queda como está."; }
    fi
    if [ "$enlazar" = 1 ]; then
        if [ -e "$w" ] || [ -L "$w" ]; then
            mkdir -p "$resp/Pictures"; mv "$w" "$resp/Pictures/wallpapers"
            echo "respaldado: ~/Pictures/wallpapers"
        fi
        ln -s "$D/wallpapers" "$w"
    fi
fi
mkdir -p "$HOME/Videos/wallpapers"   # los animados: fuera del repo (ver wallpapers/animados.txt)

paso "Archivos del sistema"
sudo cp -r "$D/system/etc/." /etc/
# weston.ini apaga DP-1 y deja el login en DP-2: sin DP-2 dejaría el login en negro
if ! cat /sys/class/drm/card*-DP-2/status 2>/dev/null | grep -qx connected; then
    sudo truncate -s 0 /etc/sddm/weston.ini
    aviso "No hay monitor DP-2: revisa la tabla de monitores del README."
fi
# es_MX solo para la fecha del bloqueo (hyprlock.conf); el sistema sigue en su idioma
sudo sed -i 's/^#\(es_MX\.UTF-8 UTF-8\)/\1/' /etc/locale.gen && sudo locale-gen || aviso "No se pudo generar es_MX."
sudo install -d -o "$USER" -g "$(id -gn)" -m 755 /var/lib/sddm-isla
# tema, iconos, cursor y fuentes de las apps
cargar_gtk=(dconf load /org/gnome/desktop/interface/)
[ -n "${WAYLAND_DISPLAY:-}" ] || cargar_gtk=(dbus-run-session -- "${cargar_gtk[@]}")   # desde la TTY no hay bus gráfico
"${cargar_gtk[@]}" < "$D/system/gnome-interface.dconf" || aviso "No se cargaron los ajustes de GTK."

paso "Servicios"
systemctl --user daemon-reload
for u in hypridle.service hyprpolkitagent.service; do
    systemctl --user enable "$u" || aviso "No se pudo activar $u"
done
sudo systemctl enable --force sddm.service || aviso "No se pudo activar sddm"
sudo systemctl enable sshd.service || aviso "No se pudo activar sshd"
systemctl is-enabled --quiet NetworkManager.service ||
    sudo systemctl enable NetworkManager.service || aviso "No se pudo activar NetworkManager"
[ "$(systemctl get-default)" = graphical.target ] || sudo systemctl set-default graphical.target
[ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"

paso "Fondo inicial"
# sin compositor: `wall` deja current.jpg, el estado y los colores para el primer inicio
estado="$HOME/.local/state"
img=$(cat "$estado/quickshell/wallpaper" 2>/dev/null)
colores="$HOME/.config/foot/colors.ini"   # lo genera matugen; no está en el repo
if [ ! -f "$img" ] || [ ! -f "$estado/wallpaper/current.jpg" ] || [ ! -s "$colores" ] ||
   [ ! -s "$estado/quickshell/paleta.json" ]; then
    [ -f "$img" ] || img=$(find -H "$w" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' \
        -o -iname '*.png' -o -iname '*.webp' \) | LC_ALL=C sort | head -1)
    if [ -f "$img" ]; then
        "$HOME/.local/bin/wall" "$img" || aviso "No se pudo preparar el fondo."
    else
        aviso "No hay wallpapers en ~/Pictures/wallpapers."
    fi
fi

[ -e "$colores" ] || touch "$colores"      # foot lo incluye: que exista aunque matugen falle

paso "Tema del login"
"$HOME/.local/bin/sddm-wall" --instalar || aviso "Corre 'sddm-wall --instalar' después de elegir un fondo."

# ¿Quickshell se compiló con otra versión de Qt? (ver "Si Quickshell falla" en el README)
qt=$(pacman -Q qt6-base 2>/dev/null | sed 's/^[^ ]* //; s/-.*//')
if [ -n "$qt" ] && [ -x /usr/bin/quickshell ] && ! strings -a /usr/bin/quickshell | grep -xF -- "$qt" >/dev/null; then
    aviso "Quickshell no se compiló con tu Qt ($qt). Si falla, sigue 'Si Quickshell falla' en el README."
fi

paso "Listo"
guardar_pendientes
if [ ${#saltados[@]} -gt 0 ]; then
    aviso "Quedaron pendientes:"; printf '   - %s\n' "${saltados[@]}"
    echo "Anotados en $PEND (se reintentan al volver a correr esto)."
fi
echo "Log completo: $LOG"
read -rp "¿Reiniciar ahora? [s/N] " r </dev/tty || r=
case $r in [sS]*) sudo systemctl reboot ;; esac
