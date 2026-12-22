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
