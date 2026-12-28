---------------------
---- AUTOARRANQUE ----
---------------------
-- hypridle, hyprpolkitagent y los portales arrancan solos como servicios de usuario
-- (Hyprland 0.57 activa graphical-session.target por su cuenta).

hl.on("hyprland.start", function()
    hl.exec_cmd("foot --server")
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("qs")
    hl.exec_cmd("~/.local/bin/wall --restaurar")   -- el fondo guardado
end)

---------------
---- ENTORNO ----
---------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
