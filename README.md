# dotfiles

Mi escritorio en CachyOS: **niri** (principal) y **Hyprland**, con un shell propio en
**Quickshell** (isla dinámica, launcher, notificaciones, menú de sesión), **foot**,
**hypridle + hyprlock** y un tema de **SDDM** propio. Estilo cristal en blanco y negro,
todo recto, sin bordes.

## Instalar (en un CachyOS mínimo, sin escritorio)

Desde la TTY, con tu usuario (no root) y con internet:

```sh
curl -fsSL https://raw.githubusercontent.com/GeraGCKM/dotfiles/main/install.sh | bash
```

Y al terminar, reiniciar.

`install.sh` instala git, clona el repo en `~/dotfiles` (o lo actualiza) y corre `instalar.sh`, que:
- pide la contraseña de sudo una vez y actualiza el sistema;
- instala los paquetes de `paquetes/repo.txt` y `paquetes/aur.txt` (siempre la versión actual), sin confirmar;
- si un paquete ya no existe o cambió de nombre, pregunta qué hacer con ese y sigue con los demás;
  lo que se salte o falle queda en `~/.local/state/dotfiles/pendientes`;
- enlaza las configs con GNU Stow (lo que estorbe lo respalda en `~/.dotfiles-respaldo-FECHA`);
- enlaza los wallpapers, copia los archivos del sistema, activa servicios (SDDM, SSH, NetworkManager),
  pone zsh, el fondo inicial y el tema del login;
- deja un log en `instalar-FECHA.log`. Se puede correr varias veces (`~/dotfiles/instalar.sh`).

No toca el firewall, los kernels, el cargador de arranque, Secure Boot ni snapper.

Para que el respaldo diario suba a GitHub: `gh auth login && gh auth setup-git`.

## Wallpapers

Viven en `wallpapers/` y `~/Pictures/wallpapers` es un enlace a esa carpeta: lo que guardes ahí
aparece en el selector de la isla y `dots guardar` lo sube en un commit aparte (`wallpapers: FECHA`).
Si ya tenías una carpeta propia, el instalador la junta (sin sobrescribir) y respalda la original.
Las imágenes no son mías: el crédito es de sus autores (ver `wallpapers/README.md`).
No se suben archivos de más de 50 MB. El repo es público: no metas ahí fotos personales.

## Estructura

| Carpeta | Qué es |
|---|---|
| `home/` | configs, enlazadas en `~` con Stow (`.config/niri`, `hypr`, `quickshell`, `foot`, `matugen`, `fontconfig`, `zed`, `micro`, `.local/bin`, `.zshrc`, tema de SDDM) |
| `system/` | archivos de `/etc` (SDDM, weston del login), plantilla del hook de pacman y ajustes de GTK |
| `paquetes/` | listas de paquetes (repos y AUR); `excluir.txt` es lo que nunca se anota |
| `wallpapers/` | fondos de pantalla |

## Mantenerlo al día

- `dots estado`: qué cambió.
- `dots guardar`: actualiza las listas de paquetes, hace commit y sube.
- Un hook de pacman actualiza las listas al instalar o quitar paquetes, y un timer de systemd
  corre `dots guardar` una vez al día.

## Si Quickshell falla

El instalador pone la versión normal de los repos, **no** una versión propia. A veces Qt se
actualiza antes que Quickshell; entonces sale el aviso "built against Qt X" y la isla puede fallar.
Pasó en diciembre de 2026: Quickshell 0.3.2 venía compilado con Qt 6.12.0 y el sistema ya tenía 6.12.1.

La solución fue recompilarlo contra el Qt instalado:

```sh
cd /tmp && git clone https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git \
  && cd quickshell && sed -i 's/^pkgrel=.*/pkgrel=1.2/' PKGBUILD \
  && makepkg -sirc && cd ~ && rm -rf /tmp/quickshell
```

Es temporal: cuando los repos saquen una versión más nueva, `pacman -Syu` la reemplaza sola.

## Notas

- Las configs son enlaces simbólicos: para editar un **archivo** enlazado con `sed -i`, usa
  `sed -i --follow-symlinks` (o edita en un editor normal).
- No incluye: cuentas, perfil del navegador ni llaves SSH.
- No agregues conexiones SSH a la config de Zed: `dots` no la sube mientras las tenga.
