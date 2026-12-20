# dotfiles

Mi escritorio en CachyOS: **niri** (principal) y **Hyprland**, con un shell propio en
**Quickshell** (isla dinámica, launcher, notificaciones, menú de sesión), **foot**,
**hypridle + hyprlock** y un tema de **SDDM** propio. Estilo cristal en blanco y negro,
todo recto, sin bordes.

## Instalar (en un CachyOS recién instalado)

```sh
sudo pacman -S --needed git
git clone https://github.com/GeraGCKM/dotfiles ~/dotfiles
~/dotfiles/instalar.sh
```

El instalador:
- instala los paquetes de `paquetes/repo.txt` y `paquetes/aur.txt` (siempre la versión actual);
- si un paquete ya no existe o cambió de nombre, pregunta qué hacer con ese y sigue con los demás;
- no toca lo que ya está instalado;
- enlaza las configs con GNU Stow (lo que estorbe lo respalda en `~/.dotfiles-respaldo-FECHA`);
- copia los archivos del sistema (`system/etc`), activa servicios e instala el tema del login;
- deja un log en `instalar-FECHA.log`. Se puede correr varias veces.

Después: copiar los wallpapers a `~/Pictures/wallpapers`, correr `wall <imagen>` y reiniciar.
Para que el respaldo diario suba a GitHub: `gh auth login && gh auth setup-git`.

## Estructura

| Carpeta | Qué es |
|---|---|
| `home/` | configs, enlazadas en `~` con Stow (`.config/niri`, `hypr`, `quickshell`, `foot`, `matugen`, `fontconfig`, `.local/bin`, `.zshrc`, tema de SDDM) |
| `system/` | archivos de `/etc` (SDDM, weston del login, hook de pacman) y ajustes de GTK |
| `paquetes/` | listas de paquetes instalados a mano (repos y AUR) |

## Mantenerlo al día

- `dots estado`: qué cambió.
- `dots guardar`: actualiza las listas de paquetes, hace commit y sube.
- Un hook de pacman actualiza las listas al instalar o quitar paquetes, y un timer de systemd
  corre `dots guardar` una vez al día.

## Notas

- Las configs son enlaces simbólicos: para editar un **archivo** enlazado con `sed -i`, usa
  `sed -i --follow-symlinks` (o edita en un editor normal).
- Quickshell se recompiló localmente contra la versión de Qt del sistema. Si aparece el aviso
  "built against Qt X", recompilarlo:
  ```sh
  cd /tmp && git clone https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git \
    && cd quickshell && sed -i 's/^pkgrel=.*/pkgrel=1.2/' PKGBUILD \
    && makepkg -sirc && cd ~ && rm -rf /tmp/quickshell
  ```
- No incluye: cuentas, perfil del navegador, llaves SSH ni wallpapers.
