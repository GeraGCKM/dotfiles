-------------------
---- AYUDANTES ----
-------------------

-- En 0.57.0 los binds con hl.dsp.* directo podían registrarse y no hacer nada;
-- envolverlos en una función que llama hl.dispatch funciona siempre.
local function d(dsp) return function() hl.dispatch(dsp) end end
local function run(cmd) return d(hl.dsp.exec_cmd(cmd)) end
local function lm(msg) return d(hl.dsp.layout(msg)) end      -- mensajes del layout dwindle

local mod = "SUPER"
local function key(k) return mod .. " + " .. k end

----------------
---- ATAJOS ----
----------------

-- --- Apps ---
hl.bind(key("Return"),     run("footclient"))
hl.bind(key("B"),          run("helium-browser"))
hl.bind(key("Z"),          run("zeditor"))
hl.bind(key("E"),          run("nautilus --new-window"))
hl.bind(key("ALT + E"),    run("footclient -e yazi"))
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

-- --- Mover ventanas ---
hl.bind(key("CTRL + H"), d(hl.dsp.window.move({ direction = "left" })))
hl.bind(key("CTRL + L"), d(hl.dsp.window.move({ direction = "right" })))
hl.bind(key("CTRL + J"), d(hl.dsp.window.move({ direction = "down" })))
hl.bind(key("CTRL + K"), d(hl.dsp.window.move({ direction = "up" })))

-- --- Monitores ---
hl.bind(key("SHIFT + CTRL + H"), d(hl.dsp.window.move({ monitor = "-1" })))
hl.bind(key("SHIFT + CTRL + L"), d(hl.dsp.window.move({ monitor = "+1" })))

-- --- Divisiones (dwindle) ---
hl.bind(key("bracketleft"),  lm("swapsplit"))                                -- intercambiar las dos mitades
hl.bind(key("bracketright"), lm("movetoroot"))                               -- subir la ventana a la raíz
hl.bind(key("W"),            d(hl.dsp.group.toggle()))                       -- grupo en pestañas
hl.bind(key("R"),            lm("togglesplit"))                              -- división horizontal/vertical
hl.bind(key("F"),            d(hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" })))
hl.bind(key("SHIFT + F"),    d(hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })))
hl.bind(key("C"),            d(hl.dsp.window.center()))                      -- centrar ventana flotante
hl.bind(key("minus"),        lm("splitratio -0.1"))
hl.bind(key("equal"),        lm("splitratio +0.1"))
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
hl.bind(key("mouse_down"), d(hl.dsp.focus({ direction = "right" })))
hl.bind(key("mouse_up"),   d(hl.dsp.focus({ direction = "left" })))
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
hl.bind(key("SHIFT + S"), run("~/.local/bin/captura region"))
hl.bind(key("CTRL + S"),  run("~/.local/bin/captura pantalla"))
hl.bind(key("ALT + S"),   run("~/.local/bin/captura ventana"))
hl.bind(key("SHIFT + A"), run("~/.local/bin/captura anotar"))    -- área → satty
