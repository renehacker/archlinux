-- Fenster- und Layer-Regeln (allgemein)

-- Maximieren-Anfragen von Anwendungen ignorieren
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Drag-Probleme mit XWayland-Fenstern beheben
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Hyprland-Run-Fenster oben in der Mitte
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- Waydroid: als normales Fenster kacheln, kein Blur/Schatten
hl.window_rule({
    name  = "waydroid",
    match = { class = "^Waydroid$" },
    float = false,
    no_blur = true,
    no_shadow = true,
})
