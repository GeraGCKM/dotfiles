-------------------
---- MONITORES ----
-------------------

local principal = "DP-2"   -- donde aparece el cursor al entrar

hl.monitor({ output = "DP-1", mode = "1920x1080@165", position = "0x0",    scale = 1 })
hl.monitor({ output = principal, mode = "1920x1080@165", position = "1920x0", scale = 1 })
hl.monitor({ output = "",     mode = "preferred",     position = "auto",   scale = "auto" })

hl.config({ cursor = { default_monitor = principal } })
