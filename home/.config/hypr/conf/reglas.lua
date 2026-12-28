-------------------------
---- CAPAS (Quickshell) ----
-------------------------

-- la isla y el launcher animan solos: sin la animación de Hyprland encima
hl.layer_rule({ name = "qs-sin-animacion", match = { namespace = "^qs-" }, no_anim = true })
-- blur solo donde hay negro (el lienzo transparente no se difumina)
hl.layer_rule({ name = "qs-blur", match = { namespace = "^qs-island$" }, blur = true, ignore_alpha = 0.3 })
-- el launcher tiene sombra: su límite es más alto, para difuminar solo la caja
hl.layer_rule({ name = "qs-blur-launcher", match = { namespace = "^qs-launcher$" }, blur = true, ignore_alpha = 0.55 })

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

-- Nautilus translúcido (el blur global ya está activo)
hl.window_rule({ name = "nautilus-translucido", match = { class = "^org\\.gnome\\.Nautilus$" }, opacity = "0.9" })
