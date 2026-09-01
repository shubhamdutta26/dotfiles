-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Managed by im0001gt.screens (Screens bar panel).

local omarchy_gdk_scale = 1
hl.env("GDK_SCALE", tostring(omarchy_gdk_scale))

-- BEGIN im0001gt.screens
hl.monitor({ output = "desc:Microstep G274QPX CC2H424300282", mode = "2560x1440@240.00", position = "0x0", scale = 1.25, vrr = 0 })
hl.monitor({ output = "desc:Dell Inc. DELL U2421HE B133W83", mode = "1920x1080@60.00", position = "2048x0", scale = 1.0, vrr = 0 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
hl.config({ misc = { vrr = 0 }, render = { cm_auto_hdr = 0 } })
-- END im0001gt.screens
