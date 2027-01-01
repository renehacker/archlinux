-- Look and Feel: Gaming / Performance
-- Gap 2, Border 1, keine Rundungen, kein Blur, keine Schatten.
-- Animationen global aus – einzige Ausnahme: vertikaler Workspace-Wechsel.

hl.config({
    general = {
        gaps_in  = 2,
        gaps_out = 2,

        border_size = 1,

        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },

        resize_on_border = false,

        -- Kein Tearing (VRR ist aus)
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding = 0,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled = false,
        },

        blur = {
            enabled = false,
        },
    },

    animations = {
        -- true, damit die Workspace-Animation unten überhaupt laufen darf;
        -- alle anderen Zweige werden über "global = false" abgeschaltet.
        enabled = true,
    },

    misc = {
        -- VRR global aus (zusätzlich pro Monitor in 10-monitors.lua)
        vrr = 0,
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    render = {
        -- Kein Direct Scanout (gewünscht; Monitore flackern sonst ggf. mit VRR)
        direct_scanout = 0,
    },
})

-- Kurve für den Workspace-Wechsel
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

-- Alle Animationen aus ...
hl.animation({ leaf = "global", enabled = false })

-- ... außer Workspace-Wechsel vertikal (slidevert): Workspaces liegen
-- optisch untereinander. workspacesIn/workspacesOut/specialWorkspace erben das.
hl.animation({
    leaf    = "workspaces",
    enabled = true,
    speed   = 3,
    bezier  = "quick",
    style   = "slidevert",
})
