-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Managed by im0001gt.screens (Screens bar panel).

local omarchy_gdk_scale = 1
hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))

-- BEGIN im0001gt.screens
hl.monitor({ output = "desc:Dell Inc. DELL P2419H 5YXJ2Y2", mode = "1920x1080@60.00", position = "0x0", scale = 1.0, vrr = 0 })
hl.monitor({ output = "desc:Dell Inc. DELL P2419H 7NZJ2Y2", mode = "1920x1080@60.00", position = "1920x0", scale = 1.0, vrr = 0 })
hl.monitor({ output = "eDP-1", mode = "1920x1080@60.00", position = "0x0", scale = 1.25, vrr = 0 })
hl.config({ misc = { vrr = 0 }, render = { cm_auto_hdr = 0 } })
-- END im0001gt.screens
