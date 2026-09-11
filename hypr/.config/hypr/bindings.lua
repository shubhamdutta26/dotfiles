-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")
hl.unbind("SUPER + SHIFT + P")
  
-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

-- Custom binds
o.bind("SUPER + SHIFT + Z", "Zotero", "zotero")
o.bind("SUPER + SHIFT + K", "Zettlr", "zettlr")
o.bind("SUPER + SHIFT + P", "Pika Backup", "pika-backup")
o.bind("SUPER + SHIFT + C", "Proton Calendar", "omarchy-launch-webapp https://calendar.proton.me")
o.bind("SUPER + SHIFT + D", "SSH to diagonalley", "foot -e ssh shubham@192.168.1.2")
o.bind("SUPER + SHIFT + A", "SSH to androidstuff", "foot -e ssh shubham@192.168.1.5")
o.bind("SUPER + SHIFT + M", "WhatsApp", "omarchy-launch-webapp https://web.whatsapp.com")
o.bind("SUPER + SHIFT + S", "Signal", "signal-desktop")
o.bind("SUPER + SHIFT + R", "RStudio", "rstudio")
o.bind("SUPER + SHIFT + G", "Counter-Strike 2", "steam steam://rungameid/730")
o.bind("SUPER + SHIFT + Y", "Snapgene", "snapgene")
