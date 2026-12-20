#!/usr/bin/env bash
# instalar.sh — restaura el escritorio en un CachyOS recién instalado.
# Se puede correr varias veces: lo que ya está, lo salta.
# Si un paquete ya no existe, pregunta qué hacer con ESE y sigue con los demás.
set -uo pipefail

D=$(cd "$(dirname "$0")" && pwd)
LOG="$D/instalar-$(date +%Y%m%d-%H%M).log"
exec > >(tee -a "$LOG") 2>&1
saltados=()

paso()  { printf '\n\033[1m== %s\033[0m\n' "$*"; }
aviso() { printf '\033[33m!! %s\033[0m\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "No lo corras como root (pide sudo solo)."; exit 1; }
command -v pacman >/dev/null || { echo "Esto es para Arch/CachyOS."; exit 1; }

instalar_uno() {   # $1 nombre, $2 repo|aur
    if [ "$2" = repo ]; then sudo pacman -S --needed "$1"; else paru -S --needed "$1"; fi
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
                   echo "-> '$p' cambiado por '$nuevo' en $(basename "$lista")"
                   return 0
               fi
               aviso "Tampoco se pudo instalar '$nuevo'." ;;
            s) saltados+=("$p ($tipo, saltado)"); return 0 ;;
            a) echo "Abortado."; exit 1 ;;
        esac
    done
}

paso "Actualizando el sistema"
sudo pacman -Syu

paso "Herramientas base"
sudo pacman -S --needed git stow paru github-cli

paso "Paquetes de los repos"
disponibles=$(pacman -Slq | sort -u)
ok=()
while read -r p; do
    [ -n "$p" ] || continue
    pacman -Qq "$p" >/dev/null 2>&1 && continue   # ya instalado: no reinstalar ni bajar versión
    if grep -qxF "$p" <<<"$disponibles"; then ok+=("$p"); else resolver "$p" "$D/paquetes/repo.txt" repo; fi
done < "$D/paquetes/repo.txt"
if [ ${#ok[@]} -gt 0 ] && ! sudo pacman -S --needed "${ok[@]}"; then
    aviso "Falló la instalación en bloque; voy uno por uno."
    for p in "${ok[@]}"; do sudo pacman -S --needed "$p" || saltados+=("$p (repo, falló)"); done
fi

paso "Paquetes del AUR"
paru -Sua || aviso "No se pudieron actualizar los del AUR."
while read -r p; do
    [ -n "$p" ] || continue
    pacman -Qq "$p" >/dev/null 2>&1 && continue   # ya instalado: no reinstalar ni bajar versión
    if ! paru -Si --aur "$p" >/dev/null 2>&1; then resolver "$p" "$D/paquetes/aur.txt" aur; continue; fi
    paru -S --needed "$p" || saltados+=("$p (aur, falló al compilar)")
done < "$D/paquetes/aur.txt"

paso "Enlazando configs (lo que estorbe se respalda)"
resp="$HOME/.dotfiles-respaldo-$(date +%Y%m%d-%H%M)"
# carpetas que NO se enlazan completas (otros programas escriben en ellas)
mkdir -p ~/.config/systemd/user ~/.local/bin ~/.local/share ~/.local/share/applications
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
    case $e in .config/systemd) for u in .config/systemd/user/*; do respaldar "$u"; done ;; *) respaldar "$e" ;; esac
done
cd "$D"
stow -R -d "$D" -t "$HOME" home || aviso "stow tuvo problemas: revisa arriba."

paso "Archivos del sistema"
sudo cp -r "$D/system/etc/." /etc/
sudo install -d -o "$USER" -g "$USER" -m 755 /var/lib/sddm-isla
dconf load /org/gnome/desktop/interface/ < "$D/system/gnome-interface.dconf" || aviso "No se cargaron los ajustes de GTK."

paso "Servicios"
systemctl --user daemon-reload
for u in hypridle.service hyprpolkitagent.service dots-guardar.timer; do
    systemctl --user enable "$u" || aviso "No se pudo activar $u"
done
[ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || chsh -s /usr/bin/zsh

paso "Tema del login"
"$HOME/.local/bin/sddm-wall" --instalar || aviso "Corre 'sddm-wall --instalar' después de elegir un fondo."

if ! git -C "$D" diff --quiet -- paquetes; then
    git -C "$D" commit -qm "paquetes: nombres corregidos al instalar" -- paquetes && echo "Listas corregidas guardadas en git."
fi

paso "Listo"
if [ ${#saltados[@]} -gt 0 ]; then
    aviso "Quedaron pendientes:"; printf '   - %s\n' "${saltados[@]}"
fi
echo "Falta: iniciar sesión en GitHub (gh auth login && gh auth setup-git),"
echo "copiar tus wallpapers a ~/Pictures/wallpapers, correr 'wall <imagen>' y reiniciar."
echo "Log completo: $LOG"
