-- ~/.config/hypr/hyprland.lua
-- Hyprland-Konfiguration (Lua), modular aufgebaut, Session über UWSM.
--
-- Module liegen unter ~/.config/hypr/modules/ und werden hier per require geladen.
-- Jedes require läuft in einem eigenen Scope: ein Fehler in einem Modul stoppt
-- nicht die anderen Module.
--
-- Umgebungsvariablen stehen NICHT hier, sondern in:
--   ~/.config/uwsm/env           (Session-weit: Cursor, Toolkit, Wayland)
--   ~/.config/uwsm/env-hyprland  (nur Hyprland: HYPR*, AQ*)
-- Autostart-Dienste (z. B. Noctalia) laufen über systemd/UWSM, nicht über exec-once.

require("modules.10-monitors")
require("modules.20-look")
require("modules.30-input")
require("modules.40-layouts")
require("modules.50-binds")
require("modules.60-workspaces")
require("modules.70-rules")
require("modules.80-noctalia")

-- For Noctalia Color templates
require("noctalia").apply_theme()
