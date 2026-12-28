#!/usr/bin/env bash
# install.sh — arranque en una línea desde un CachyOS mínimo:
#   curl -fsSL https://raw.githubusercontent.com/GeraGCKM/dotfiles/main/install.sh | bash
# Clona (o actualiza) ~/dotfiles y le pasa el control a instalar.sh.
# Todo va dentro de main(): si la descarga se corta a medias, no se ejecuta nada.
set -euo pipefail

main() {
    local url=https://github.com/GeraGCKM/dotfiles d="$HOME/dotfiles" origen=""

    [ "$(id -u)" -ne 0 ] || { echo "No lo corras como root (pide sudo solo)." >&2; exit 1; }
    command -v pacman >/dev/null || { echo "Esto es para Arch/CachyOS." >&2; exit 1; }

    if ! command -v git >/dev/null; then
        sudo pacman -S --needed --noconfirm git </dev/tty ||
            sudo pacman -Syu --needed --noconfirm git </dev/tty
    fi

    [ -d "$d/.git" ] && origen=$(git -C "$d" remote get-url origin 2>/dev/null || true)
    case ${origen%.git} in
        *github.com[:/]GeraGCKM/dotfiles)
            git -C "$d" pull --ff-only || echo "!! No se pudo actualizar ~/dotfiles; sigo con la copia local." >&2 ;;
        *)
            if [ -e "$d" ] || [ -L "$d" ]; then
                local resp
                resp="$d.respaldo-$(date +%Y%m%d-%H%M%S)"
                mv "$d" "$resp"
                echo "Ya había otro ~/dotfiles; lo moví a $resp"
            fi
            git clone "$url" "$d" ;;
    esac

    exec bash "$d/instalar.sh" </dev/tty
}

main "$@"
