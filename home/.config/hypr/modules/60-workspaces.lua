-- Workspace-Zuordnung und App-Workspaces
--
-- 1–5  -> BenQ EX3210R (DP-1, rechts)
-- 6–10 -> AOC Q27G2G4  (DP-3, links)
--
-- persistent = true: Workspaces bleiben auch leer erhalten, damit Noctalia
-- sie in der Workspace-Anzeige darstellen kann. Die Workspaces liegen
-- vertikal untereinander (slidevert-Animation in 20-look.lua).

for ws = 1, 5 do
    hl.workspace_rule({
        workspace  = tostring(ws),
        monitor    = "DP-1",
        persistent = true,
    })
end

for ws = 6, 10 do
    hl.workspace_rule({
        workspace  = tostring(ws),
        monitor    = "DP-3",
        persistent = true,
    })
end

-- Apps immer auf ihrem festen Workspace öffnen
-- (starten über die Keybinds in 50-binds.lua)

-- Browser (SUPER+B) -> Workspace 1
hl.window_rule({
    name      = "browser-ws1",
    match     = { class = "^[Gg]oogle-chrome$" },
    workspace = "1",
})

-- opencode-desktop (SUPER+A) -> Workspace 2
hl.window_rule({
    name      = "opencode-ws2",
    match     = { class = "^ai\\.opencode\\.desktop$" },
    workspace = "2",
})

-- Steam-Client (SUPER+S) -> Workspace 4
hl.window_rule({
    name      = "steam-client-ws4",
    match     = { class = "^(steam|Steam)$" },
    workspace = "4",
})

-- Proton-Spiele tragen die Klasse "steam_app_<appid>" -> Workspace 5.
-- Native Linux-Spiele haben beliebige Klassen und werden zusätzlich vom
-- Skript steam-workspace.py (systemd-User-Service) über die Steam-Umgebung
-- (SteamAppId/SteamGameId) erkannt und auf Workspace 5 verschoben.
hl.window_rule({
    name      = "steam-proton-game-ws5",
    match     = { class = "^steam_app_[0-9]+$" },
    workspace = "5",
})
