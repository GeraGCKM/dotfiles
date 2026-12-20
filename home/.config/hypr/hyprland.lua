-- ~/.config/hypr/hyprland.lua — Hyprland 0.57 (config en Lua). Mismos atajos que niri.
-- Respaldo de la config anterior: hyprland.lua.bak-17dic
-- Errores de config: hyprctl --instance 0 configerrors

-------------------
---- AYUDANTES ----
-------------------

-- En 0.57.0 los binds con hl.dsp.* directo podían registrarse y no hacer nada;
-- envolverlos en una función que llama hl.dispatch funciona siempre.
local function d(dsp) return function() hl.dispatch(dsp) end end
local function run(cmd) return d(hl.dsp.exec_cmd(cmd)) end
local function lm(msg) return d(hl.dsp.layout(msg)) end      -- mensajes del layout scrolling

local mod = "SUPER"
local function key(k) return mod .. " + " .. k end

-------------------
---- MONITORES ----
-------------------

hl.monitor({ output = "DP-1", mode = "1920x1080@165", position = "0x0",    scale = 1 })
hl.monitor({ output = "DP-2", mode = "1920x1080@165", position = "1920x0", scale = 1 })
hl.monitor({ output = "",     mode = "preferred",     position = "auto",   scale = "auto" })

---------------------
---- AUTOARRANQUE ----
---------------------
-- hypridle, hyprpolkitagent y los portales arrancan solos como servicios de usuario
-- (Hyprland 0.57 activa graphical-session.target por su cuenta).

hl.on("hyprland.start", function()
    hl.exec_cmd("foot --server")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("qs")
end)

---------------
---- ENTORNO ----
---------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")

----------------
---- ASPECTO ----
----------------

hl.config({
    general = {
        gaps_in     = 1,          -- 2 px entre ventanas
        gaps_out    = 5,          -- 5 px al borde (igual que gaps + struts en niri)
        border_size = 0,          -- sin bordes
        layout      = "scrolling",
        resize_on_border = false,
        allow_tearing    = false,
    },

    decoration = {
        rounding = 0,             -- recto
        shadow   = { enabled = false },
        blur = {
            enabled           = true,
            size              = 6,
            passes            = 2,
            new_optimizations = true,
        },
    },

    animations = { enabled = true },

    input = {
        kb_layout          = "us",
        numlock_by_default = true,
        accel_profile      = "flat",
        sensitivity        = 0,
        follow_mouse       = 1,   -- el foco sigue al mouse (como focus-follows-mouse en niri)
    },

    -- columnas como en niri
    scrolling = {
        column_width             = 0.5,
        explicit_column_widths   = "0.333, 0.5, 0.667",
        focus_fit_method         = 1,      -- traer a la vista sin centrar
        fullscreen_on_one_column = false,
        wrap_focus               = false,
        wrap_swapcol             = false,
    },

    binds = {
        window_direction_monitor_fallback = true,   -- al llegar al borde, salta al otro monitor
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        vrr                      = 2,      -- VRR solo en pantalla completa (juegos)
        focus_on_activate        = true,
    },

    cursor    = { default_monitor = "DP-2" },
    layers    = { allow_new_top_layers_over_existing_fullscreen = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-------------------
---- ANIMACIONES ----
-------------------
-- Resortes con los mismos valores que niri: damping = proporción * 2 * sqrt(stiffness)

hl.curve("niriMove",      { type = "spring", mass = 1, stiffness = 750, damping = 46.6 })  -- 0.85
hl.curve("niriResize",    { type = "spring", mass = 1, stiffness = 750, damping = 49.3 })  -- 0.9
hl.curve("niriWorkspace", { type = "spring", mass = 1, stiffness = 900, damping = 51.0 })  -- 0.85
hl.curve("easeOutExpo",   { type = "bezier", points = { {0.16, 1}, {0.3, 1} } })
hl.curve("easeOutQuad",   { type = "bezier", points = { {0.5, 1},  {0.89, 1} } })

hl.animation({ leaf = "global",      enabled = true,  speed = 10, bezier = "default" })
hl.animation({ leaf = "windows",     enabled = true,  speed = 4,  spring = "niriMove" })
hl.animation({ leaf = "windowsMove", enabled = true,  speed = 4,  spring = "niriMove" })
hl.animation({ leaf = "windowsIn",   enabled = true,  speed = 2,  bezier = "easeOutExpo", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",  enabled = true,  speed = 1.6, bezier = "easeOutQuad", style = "popin 90%" })
hl.animation({ leaf = "fade",        enabled = true,  speed = 2,  bezier = "easeOutQuad" })
hl.animation({ leaf = "border",      enabled = false })
hl.animation({ leaf = "layers",      enabled = true,  speed = 2,  bezier = "easeOutExpo" })
hl.animation({ leaf = "workspaces",  enabled = true,  speed = 4,  spring = "niriWorkspace", style = "slidevert" })

-------------------------
---- CAPAS (Quickshell) ----
-------------------------

-- la isla y el launcher animan solos: sin la animación de Hyprland encima
hl.layer_rule({ name = "qs-sin-animacion", match = { namespace = "^qs-" }, no_anim = true })
-- blur solo donde hay negro (el lienzo transparente no se difumina)
hl.layer_rule({ name = "qs-blur", match = { namespace = "^qs-(island|launcher)$" }, blur = true, ignore_alpha = 0.3 })

--------------------------
---- REGLAS DE VENTANA ----
--------------------------

hl.window_rule({
    name  = "ignorar-maximizar",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "arreglo-arrastre-xwayland",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

----------------
---- ATAJOS ----
----------------

-- --- Apps ---
hl.bind(key("Return"),     run("footclient"))
hl.bind(key("B"),          run("brave-origin"))
hl.bind(key("Z"),          run("zeditor"))
hl.bind(key("E"),          run("footclient -e yazi"))
hl.bind(key("N"),          run("qs ipc call island toggle notifications"))
hl.bind(key("space"),      run("qs ipc call launcher toggle"))
hl.bind(key("ALT + L"),    run("loginctl lock-session"))
hl.bind(key("O"),          run("qs ipc call island toggle clock"))     -- overview de la isla

hl.bind(key("Q"),          d(hl.dsp.window.close()))

-- --- Moverse (HJKL + flechas); en el borde salta al otro monitor ---
hl.bind(key("H"),     d(hl.dsp.focus({ direction = "left" })))
hl.bind(key("L"),     d(hl.dsp.focus({ direction = "right" })))
hl.bind(key("J"),     d(hl.dsp.focus({ direction = "down" })))
hl.bind(key("K"),     d(hl.dsp.focus({ direction = "up" })))
hl.bind(key("left"),  d(hl.dsp.focus({ direction = "left" })))
hl.bind(key("right"), d(hl.dsp.focus({ direction = "right" })))
hl.bind(key("down"),  d(hl.dsp.focus({ direction = "down" })))
hl.bind(key("up"),    d(hl.dsp.focus({ direction = "up" })))

-- --- Mover ventanas / columnas ---
hl.bind(key("CTRL + H"), lm("swapcol l"))
hl.bind(key("CTRL + L"), lm("swapcol r"))
hl.bind(key("CTRL + J"), d(hl.dsp.window.move({ direction = "down" })))
hl.bind(key("CTRL + K"), d(hl.dsp.window.move({ direction = "up" })))

-- --- Monitores ---
hl.bind(key("SHIFT + CTRL + H"), d(hl.dsp.window.move({ monitor = "-1" })))
hl.bind(key("SHIFT + CTRL + L"), d(hl.dsp.window.move({ monitor = "+1" })))

-- --- Columnas ---
-- meter/sacar la ventana a la columna vecina (consume-or-expel en niri)
hl.bind(key("bracketleft"),  d(hl.dsp.window.move({ direction = "left" })))
hl.bind(key("bracketright"), d(hl.dsp.window.move({ direction = "right" })))
hl.bind(key("W"),            d(hl.dsp.group.toggle()))                       -- columna en pestañas
hl.bind(key("R"),            lm("colresize +conf"))                          -- anchos 1/3 1/2 2/3
hl.bind(key("F"),            d(hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" })))
hl.bind(key("SHIFT + F"),    d(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })))
hl.bind(key("minus"),        lm("colresize -0.1"))
hl.bind(key("equal"),        lm("colresize +0.1"))
hl.bind(key("V"),            d(hl.dsp.window.float({ action = "toggle" })))

-- --- Workspaces (m = del monitor actual; U = abajo/siguiente, I = arriba/anterior) ---
hl.bind(key("U"),        d(hl.dsp.focus({ workspace = "m+1" })))
hl.bind(key("I"),        d(hl.dsp.focus({ workspace = "m-1" })))
hl.bind(key("CTRL + U"), d(hl.dsp.window.move({ workspace = "m+1" })))
hl.bind(key("CTRL + I"), d(hl.dsp.window.move({ workspace = "m-1" })))
for i = 1, 5 do
    hl.bind(key(tostring(i)),          d(hl.dsp.focus({ workspace = i })))
    hl.bind(key("CTRL + " .. i),       d(hl.dsp.window.move({ workspace = i })))
end

-- --- Mouse ---
hl.bind(key("mouse_down"), lm("focus r"))
hl.bind(key("mouse_up"),   lm("focus l"))
hl.bind(key("mouse:272"),  hl.dsp.window.drag(),   { mouse = true })
hl.bind(key("mouse:273"),  hl.dsp.window.resize(), { mouse = true })


-- --- Volumen y multimedia (funcionan con la pantalla bloqueada) ---
hl.bind("XF86AudioRaiseVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05+ -l 1.0"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),         { locked = true })
hl.bind("XF86AudioPlay",        run("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause",       run("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",        run("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",        run("playerctl previous"),   { locked = true })

-- --- Sesión ---
hl.bind(key("SHIFT + E"), run("qs ipc call island toggle session"))   -- menú de sesión de la isla
hl.bind("CTRL + ALT + Delete", d(hl.dsp.exit()))                       -- salir directo (respaldo si qs cae)
-- apagar pantallas: un poco después de soltar las teclas (dpms directo en un atajo no es recomendable)
hl.bind(key("SHIFT + P"), run("sh -c 'sleep 0.3; ~/.local/bin/monitors off'"))

-- --- Capturas (como niri: guardan en ~/Pictures/Screenshots y copian al portapapeles) ---
hl.bind(key("SHIFT + S"), run("/home/gryy/.local/bin/captura region"))
hl.bind(key("CTRL + S"),  run("/home/gryy/.local/bin/captura pantalla"))
hl.bind(key("ALT + S"),   run("/home/gryy/.local/bin/captura ventana"))
