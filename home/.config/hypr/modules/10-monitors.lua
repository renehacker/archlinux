-- Monitore
--
-- Links:  AOC Q27G2G4  (DP-3) – 2560x1440 @ 143.91 Hz (EDID-Maximum; 144.00 gibt es nicht)
-- Rechts: BenQ EX3210R (DP-1) – 2560x1440 @ 144.01 Hz (144 Hz; 165 Hz wird bewusst nicht genutzt)
--
-- Beide: Skalierung 1, VRR aus, 10-bit Farbtiefe, sRGB-Preset.
-- Falls sich die Anschlüsse ändern, stattdessen desc:-Selektoren verwenden:
--   "desc:AOC Q27G2G4" und "desc:BNQ BenQ EX3210R"

hl.monitor({
    output   = "DP-3",
    mode     = "2560x1440@143.91",
    position = "0x0",
    scale    = 1,
    vrr      = 0,
    bitdepth = 10,
    cm       = "srgb",
})

hl.monitor({
    output   = "DP-1",
    mode     = "2560x1440@144.01",
    position = "2560x0",
    scale    = 1,
    vrr      = 0,
    bitdepth = 10,
    cm       = "srgb",
})
