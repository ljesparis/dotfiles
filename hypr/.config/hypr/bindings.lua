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

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

-- Restore minimized windows without the dock
o.bind("SUPER + ALT + M", "Restore minimized windows", os.getenv("HOME") .. "/.local/bin/restore-minimized")

-- YouTube in the default browser instead of a Chrome web app window
o.rebind("SUPER + SHIFT + Y", "YouTube", "omarchy-launch-browser https://youtube.com/")

-- Remaining web apps in the default browser too
for _, app in ipairs({
  { "SUPER + SHIFT + C", "Calendar", "https://app.hey.com/calendar/weeks/" },
  { "SUPER + SHIFT + E", "Email", "https://app.hey.com" },
  { "SUPER + SHIFT + ALT + E", "New email", "https://app.hey.com/messages/new" },
  { "SUPER + SHIFT + ALT + G", "WhatsApp", "https://web.whatsapp.com/" },
  { "SUPER + SHIFT + P", "Google Photos", "https://photos.google.com/" },
  { "SUPER + SHIFT + S", "Google Maps", "https://maps.google.com/" },
  { "SUPER + SHIFT + X", "X", "https://x.com/" },
  { "SUPER + SHIFT + ALT + X", "X Post", "https://x.com/compose/post" },
}) do
  o.rebind(app[1], app[2], "omarchy-launch-browser " .. app[3])
end

-- No ChatGPT, Grok or Google Messages: drop Omarchy's default bindings too
hl.unbind("SUPER + SHIFT + A")
hl.unbind("SUPER + SHIFT + ALT + A")
hl.unbind("SUPER + SHIFT + CTRL + G")
