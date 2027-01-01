-- Keybinds
--
-- GUI-Programme werden über "uwsm-app --" als systemd-Scopes gestartet (UWSM).
-- Ziel-Workspaces der Apps stehen als Window-Rules in 60-workspaces.lua:
--   Browser (SUPER+B)        -> Workspace 1
--   opencode-desktop (SUPER+A) -> Workspace 2
--   Steam (SUPER+S)          -> Workspace 4
--   Steam-Spiele             -> Workspace 5 (siehe steam-workspace.py)
-- Noctalia-Aktionen laufen über "noctalia msg ..." (IPC).

local mainMod = "SUPER"

local terminal    = "kitty"
local fileManager = "nautilus"
local browser     = "google-chrome-stable"
local editor      = "opencode-desktop"
local steam       = "steam"

local noctalia = "noctalia msg "

-- Programme
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd("uwsm-app -- " .. terminal))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd("uwsm-app -- " .. fileManager))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd("uwsm-app -- " .. browser))
hl.bind(mainMod .. " + A",      hl.dsp.exec_cmd("uwsm-app -- " .. editor))
hl.bind(mainMod .. " + S",      hl.dsp.exec_cmd("uwsm-app -- " .. steam))

-- Fenster
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit")) -- nur Dwindle

-- Session sauber über UWSM beenden (statt Hyprland-exit)
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("uwsm stop"))

-- Noctalia: Launcher, Control Center, Einstellungen, Fensterwechsler
hl.bind(mainMod .. " + R",          hl.dsp.exec_cmd(noctalia .. "panel-toggle launcher"))
hl.bind(mainMod .. " + Space",      hl.dsp.exec_cmd(noctalia .. "panel-toggle launcher"))
hl.bind(mainMod .. " + SHIFT + S",  hl.dsp.exec_cmd(noctalia .. "panel-toggle control-center"))
hl.bind(mainMod .. " + comma",      hl.dsp.exec_cmd(noctalia .. "settings-toggle"))
hl.bind("ALT + Tab",                hl.dsp.exec_cmd(noctalia .. "window-switcher hold"))
hl.bind("ALT + SHIFT + Tab",        hl.dsp.exec_cmd(noctalia .. "window-switcher hold reverse"))

-- Fokus mit mainMod + Pfeiltasten
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Workspaces mit mainMod + [0-9] wechseln, mit mainMod + SHIFT + [0-9] verschieben
for i = 1, 10 do
    local key = i % 10 -- 10 liegt auf der Taste 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (special workspace "magic") auf mainMod + `
hl.bind(mainMod .. " + grave",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))

-- mainMod + Mausrad: Workspace wechseln (runter = nächster, hoch = vorheriger)
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- mainMod + ALT + Mausrad: aktives Fenster auf den nächsten/vorherigen Workspace mitnehmen
hl.bind(mainMod .. " + ALT + mouse_down", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mainMod .. " + ALT + mouse_up",   hl.dsp.window.move({ workspace = "e-1" }))

-- Fenster mit mainMod + LMB/RMB verschieben/größe ändern
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia: Lautstärke/Helligkeit über Noctalia (inkl. OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(noctalia .. "volume-up"),          { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(noctalia .. "volume-down"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(noctalia .. "volume-mute"),        { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(noctalia .. "brightness-up"),      { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(noctalia .. "brightness-down"),    { locked = true, repeating = true })

-- Waydroid: SUPER+W startet/fokussiert, SUPER+SHIFT+W stoppt
-- waydroid-ctl ist nur ein kurzes Steuerungsskript; die eigentliche UI startet
-- es über "uwsm-app -- waydroid show-full-ui" als eigenen UWSM-App-Scope.
-- Der Container selbst läuft als Systemdienst waydroid-container.service.
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd("/home/rene/.local/bin/waydroid-ctl start"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("/home/rene/.local/bin/waydroid-ctl stop"))
