#!/bin/sh
# Restaura el escritorio en un CachyOS recién instalado. Correr desde ~/dotfiles.
set -eu
D=$(cd "$(dirname "$0")" && pwd)

sudo pacman -S --needed - < "$D/paquetes/repo.txt"
paru -S --needed - < "$D/paquetes/aur.txt"

stow -d "$D" -t "$HOME" home

sudo cp -r "$D/system/etc/." /etc/
sudo install -d -o "$USER" -g "$USER" -m 755 /var/lib/sddm-isla
dconf load /org/gnome/desktop/interface/ < "$D/system/gnome-interface.dconf"

systemctl --user enable hypridle.service hyprpolkitagent.service
chsh -s /usr/bin/zsh

echo "Listo. Falta: copiar wallpapers a ~/Pictures/wallpapers, correr 'wall <imagen>'"
echo "y 'sddm-wall --instalar', y reiniciar."
