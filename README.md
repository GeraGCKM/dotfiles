# dotfiles

Mi escritorio en CachyOS: **niri** (principal) y **Hyprland**, con un shell propio en
**Quickshell** (isla dinámica, launcher, notificaciones, menú de sesión), **foot**,
**hypridle + hyprlock** y un tema de **SDDM** propio. Estilo cristal en blanco y negro,
con esquinas apenas redondeadas.

## Instalar (en un CachyOS mínimo, sin escritorio)

Desde la TTY, con un usuario normal (no root) y con internet:

```sh
curl -fsSL https://raw.githubusercontent.com/GeraGCKM/dotfiles/main/install.sh | bash
```

Al terminar, reiniciar.

`install.sh` instala git, clona el repo en `~/dotfiles` (o lo actualiza) y corre `instalar.sh`, que:
- pide la contraseña de sudo una vez y actualiza el sistema;
- instala los paquetes de `paquetes/repo.txt` y `paquetes/aur.txt` (siempre la versión actual), sin confirmar;
- si un paquete ya no existe o cambió de nombre, pregunta qué hacer con ese y sigue con los demás;
  lo que se salte o falle queda en `~/.local/state/dotfiles/pendientes`;
- enlaza las configs con GNU Stow (lo que estorbe lo respalda en `~/.dotfiles-respaldo-FECHA`);
- deja Helium como app predeterminada para PDF, imágenes y enlaces web, y mpv (con ModernZ) para videos y audio;
- enlaza los wallpapers, copia los archivos del sistema, activa servicios (SDDM, SSH, NetworkManager),
  pone zsh, el fondo inicial y el tema del login;
- deja un log en `instalar-FECHA.log`. Se puede correr varias veces (`~/dotfiles/instalar.sh`).

No toca el firewall, los kernels, el cargador de arranque, Secure Boot ni snapper.

## Atajos

`Super` es la tecla de Windows. En niri, `Super+Shift+/` muestra la lista en pantalla.

| Atajo | niri | Hyprland |
|---|---|---|
| `Super+Enter` | Terminal (foot) | Igual |
| `Super+Espacio` | Launcher | Igual |
| `Super+B` / `Z` / `E` | Helium / Zed / Nautilus | Igual |
| `Super+Alt+E` | yazi | Igual |
| `Super+N` | Notificaciones | Igual |
| `Super+O` | Vista general | Vista de workspaces en la isla |
| `Super+Q` | Cerrar ventana | Igual |
| `Super+H/J/K/L` o flechas | Mover el foco | Igual |
| `Super+Ctrl+H/J/K/L` | Mover la ventana o columna | Mover la ventana |
| `Super+Shift+Ctrl+H/L` | Pasar al otro monitor | Igual |
| `Super+[` / `]` | Meter o sacar la ventana de la columna | Intercambiar mitades / subir a la raíz |
| `Super+R` | Cambiar el ancho de la columna | Cambiar la dirección de la división |
| `Super+-` / `=` | Achicar / agrandar | Igual |
| `Super+W` | Columna en pestañas | Grupo en pestañas |
| `Super+C` | Centrar columna | Centrar ventana flotante |
| `Super+F` / `Shift+F` | Maximizar / pantalla completa | Igual |
| `Super+V` | Ventana flotante | Igual |
| `Super+U` / `I` | Workspace siguiente / anterior | Igual |
| `Super+1` a `5` | Ir al workspace (con `Ctrl`, mover ahí) | Igual |
| `Super+Shift+S` | Captura de un área | Igual |
| `Super+Ctrl+S` / `Alt+S` | Captura de pantalla / ventana | Igual |
| `Super+Shift+A` | Captura para anotar (satty) | Igual |
| `Super+Alt+L` | Bloquear | Igual |
| `Super+Shift+E` | Menú de sesión | Igual |
| `Super+Shift+P` | Apagar los monitores | Igual |

## Launcher

Abre solo con la barra; tras medio segundo sin escribir (o con `↓`) muestra las apps más usadas. Al
escribir salen primero las apps y debajo los archivos, buscados por nombre con `fd` en las carpetas de
`folders` (`quickshell/config/Config.qml`), sin ocultos. `Enter` abre lo elegido.

## Nautilus

Sin CSS ni temas: la transparencia y el blur los pone el compositor. Con archivos o carpetas seleccionados, el clic derecho trae en `Scripts` «Poner de
wallpaper» y «Abrir foot aquí». `instalar.sh` pone la vista de lista con carpetas desplegables y
miniaturas de imágenes de hasta 200 MB (las de video no tienen límite).

## Wallpapers

El selector de la isla tiene una pestaña por carpeta (se configuran en `quickshell/config/Config.qml`):

| Pestaña | Carpeta | ¿En el repo? |
|---|---|---|
| Imágenes | `~/Pictures/wallpapers`, enlace a `wallpapers/` | Sí: `dots guardar` las sube en un commit aparte (máximo 50 MB por archivo) |
| Animados (mp4, webm, mkv, gif) | `~/Videos/wallpapers` | No: solo los enlaces, en `wallpapers/animados.txt` |

En el selector: `←`/`→` elige, `Enter` aplica, `Tab` cambia de pestaña y `C` recorre
los modos de color de matugen (`Monochrome` es blanco y negro); también con `wall --color MODO`.

`wall ARCHIVO` pone el fondo con [skwd-paper](https://github.com/liixini/skwd-paper), tanto imágenes
como videos (sin sonido). Si falta o falla, usa `awww`; de un video muestra un cuadro fijo. Después,
matugen saca los colores de foot y el acento de la isla, una sola vez por fondo y modo.

Los fondos animados se pausan, y sueltan casi toda su memoria, mientras haya una ventana en pantalla
completa, con la sesión bloqueada o con las pantallas apagadas.

Las imágenes no son mías: el crédito es de sus autores (ver `wallpapers/README.md`).

## Estructura

| Carpeta | Qué es |
|---|---|
| `home/` | configs, enlazadas en `~` con Stow (`.config/niri`, `hypr`, `quickshell`, `foot`, `matugen`, `fontconfig`, `mpv`, `btop`, `atuin`, `zed`, `micro`, `.local/bin`, `.zshrc`, scripts de Nautilus, tema de SDDM) |
| `system/` | archivos de `/etc` (SDDM, weston del login) y ajustes de GTK |
| `paquetes/` | listas de paquetes (repos y AUR); `excluir.txt` es lo que nunca se anota |
| `wallpapers/` | fondos de pantalla y enlaces de los animados |

## Si cambias de monitor

El monitor principal es `DP-2` y el otro, `DP-1`. Cada programa tiene su propio lugar:

| Archivo | Qué cambiar |
|---|---|
| `home/.config/quickshell/config/Config.qml` | `island.screen` |
| `home/.config/niri/config.kdl` | los bloques `output` |
| `home/.config/hypr/conf/monitores.lua` | `principal` y las líneas `hl.monitor` |
| `home/.config/hypr/hyprlock.conf` | `$principal` (vacío = en todos) |
| `home/.local/share/sddm-isla/theme.conf` | `screen`; se aplica con `sddm-wall --instalar` |
| `system/etc/sddm/weston.ini` | los bloques `[output]`; se aplica con `sudo cp ~/dotfiles/system/etc/sddm/weston.ini /etc/sddm/` |

Los dos últimos son los del login y piden contraseña. En una PC sin `DP-2`, `instalar.sh` deja vacío
`/etc/sddm/weston.ini`, para que el login salga en el monitor que haya.

## Mantenerlo al día

- `dots estado`: qué cambió.
- `dots guardar`: actualiza las listas de paquetes, hace commit y sube.
- Nada se guarda ni se sube solo. Subir requiere una sesión de GitHub con acceso al repo:
  `gh auth login && gh auth setup-git`.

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

- Las configs son enlaces simbólicos: `sed -i` necesita `--follow-symlinks` para no romperlos.
- `dots` no sube la config de Zed si contiene conexiones SSH.
- No incluye cuentas, perfil del navegador ni llaves SSH.

## Licencia

[MIT](LICENSE) para las configs y los scripts. No cubre las imágenes de `wallpapers/`, que son de sus autores.
