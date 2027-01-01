-- Noctalia
--
-- Start erfolgt über den systemd-User-Service "noctalia.service"
-- (WantedBy=wayland-session@hyprland.desktop.target, UWSM), NICHT über
-- einen hyprland.start-Hook – sonst würde Noctalia doppelt gestartet.
--
-- Gaming-Profil: Blur ist global aus, daher hier auch keine Blur-Regel mehr.
-- Nur noch: Layer-Animationen aus (Noctalia animiert selbst) und
-- Einstellungsfenster schwebend in passender Größe.

local noctalia_layers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$"

hl.layer_rule({
    name    = "noctalia-no-anim",
    match   = { namespace = noctalia_layers },
    no_anim = true,
})

hl.window_rule({
    name  = "noctalia-settings",
    match = { class = "dev.noctalia.Noctalia" },
    float = true,
    size  = "monitor_w*0.5625 monitor_h*0.85",
})
