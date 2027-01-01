-- Eingabe: Tastatur (Deutsch), Maus, Touchpad, Gesten

hl.config({
    input = {
        kb_layout  = "de",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- NumLock beim Start von Hyprland einschalten
        numlock_by_default = true,

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 bis 1.0, 0 = keine Änderung

        touchpad = {
            natural_scroll = false,
        },
    },
})

-- 3-Finger-Wischgeste horizontal: Workspace wechseln
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- Gerätespezifische Einstellungen bei Bedarf z. B. so:
-- hl.device({ name = "meine-maus", sensitivity = -0.5 })
