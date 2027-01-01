# archlinux

Persönlicher Wiederherstellungspunkt meines Arch-Linux-Systems (Stand: 01.01.2027) für **rene** auf folgender Hardware:

- **CPU:** AMD Ryzen 7 5700X3D (8C/16T, Zen 3)
- **GPU:** AMD Radeon RX 7900 XT (RDNA 3, 20 GB, RADV, 10-bit)
- **RAM:** 32 GB
- **Storage:** WD Blue SN570 500 GB (Root/Boot, XFS), Crucial P1 1 TB (`/mnt/spiele`, XFS), Samsung 860 EVO 1 TB (`/mnt/daten`, XFS)
- **Monitore:** AOC Q27G2G4 links (DP-3, 2560x1440@143,91 Hz), BenQ EX3210R rechts (DP-1, 2560x1440@144,01 Hz), kein VRR
- **Audio:** HDMI/DP am BenQ, Realtek ALC1200A; Corsair H100i Platinum (USB)
- **Netzwerk:** Realtek RTL8111H Ethernet; kein WLAN/Bluetooth
- **Desktop:** Hyprland 0.57 (Lua-Config, modular), UWSM, Noctalia, linux-zen, scx_lavd, LACT, Waydroid (A17 QPR0 GAPPS 64-bit)

## Was drin ist

- `install.sh` – Wiederherstellungsskript (Pakete, Home-Configs, `/etc`, Boot-Parameter, Dienste, Icons, Waydroid)
- `sync.sh` – Snapshot des aktuellen Systems erneuern, committen und pushen
- `home/` – gespiegelte Home-Konfiguration:
  - Hyprland (`hyprland.lua`, `modules/`, `noctalia.lua`)
  - UWSM (`uwsm/env`, `uwsm/env-hyprland`)
  - User-Systemd-Units (`noctalia.service`, `steam-workspace.service`, `waydroid-icons-sync.*`)
  - WirePlumber (HDMI-Suspend aus), PipeWire (48 kHz/Quantum 512)
  - MacOS-Like-Konfiguration (`keep-dark.conf`, `overrides.conf`)
  - Noctalia `settings.toml` (**API-Key entfernt**, bitte neu eintragen), OpenCode-Regeln + MCP-Config, Kitty, Gedit, mimeapps, user-dirs
  - eigene Skripte: `waydroid-ctl`, `waydroid-icons-sync`, `steam-workspace.py`
  - `.bashrc`, `.bash_profile` (UWSM-Autologin), `.gitconfig`
- `system/` – Systemdateien:
  - `/etc`: `pacman.conf`, `makepkg.conf`, `pacman.d/mirrorlist`, `sysctl.d/99-performance.conf`, `udev/rules.d/60-ioschedulers.rules`, `modules-load.d/bbr.conf`, `systemd/zram-generator.conf`, `systemd/journald.conf.d/20-size.conf`, `systemd/system/getty@tty1.service.d/autologin.conf`, `sudoers.d/90-passwordless-rene`, `scx_loader.toml`, `lact/config.yaml`, `locale.conf`, `vconsole.conf`, `hostname`, `mkinitcpio.conf`, `NetworkManager/NetworkManager.conf`
  - `boot/`: `loader.conf`, Kernel-Parameterliste, Boot-Eintrag als Referenz
  - `fstab.reference`: nur Referenz – das Skript trägt nur die Datenplatten (`/mnt/spiele`, `/mnt/daten`) automatisch anhand der Labels ein, Root/Boot bleiben unangetastet
- `waydroid/` – `waydroid.cfg` + `wayland_keyboard.kl`
- `packages/` – `explicit-native.txt` (offizielle Repos), `explicit-foreign.txt` (`google-chrome`, `paru`)

## Was bewusst NICHT drin ist

- Secrets: SSH-Keys, `~/.config/opencode/service.json`, Chrome-/Steam-Profile, Passwörter, Cookies, Tokens
- Noctalia-API-Key (in `settings.toml` geleert) und Noctalia-Storage-Key (wird beim Restore neu erzeugt)
- Waydroid-Images und -App-Daten (`/var/lib/waydroid/images`, `~/.local/share/waydroid`) – werden vom Skript neu geladen (ca. 1,8 GB), Play-Store-Login manuell
- Steam-Spiele / Steam-Library (`/mnt/spiele/SteamLibrary`), `~/.local/share/Steam`
- Wallpapers (`~/Bilder/Wallpapers`, ca. 1,3 GB) – aus Backup auf `/mnt/daten` kopieren
- MacOS-Like-Repository und generierte Icon-Themes (werden beim Restore vom gepinnten Commit `meta/macos-like.commit` gebaut)
- `browse`-Binary (`~/.local/bin/browse`) – per `curl -fsSL https://opencode.ai/browse/install | bash` neu installieren
- `github-mcp-server`-Binary (`~/.local/bin/github-mcp-server`) – per GitHub-Release nachinstallieren (siehe „Nach dem Restore manuell“)
- GitHub-CLI-Login (`~/.config/gh`) – per `gh auth login` neu anmelden
- alte Backups (`*.bak-*`), Caches, Logs

## Voraussetzungen

Frische Arch-Installation mit:
- `systemd-boot` (oder Boot-Einträge anpassen), `linux-zen` (wird vom Skript installiert), Benutzer **rene** (andere Namen werden von `install.sh` weitgehend angepasst)
- Internetzugang, `git`, `sudo`; Basis-Tools (`base`, `base-devel` sind in der Paketliste)
- Die drei Datenträger mit den Labels **Spiele** und **Daten** (werden anhand Label erkannt; wenn du andere Laufwerke hast, `/etc/fstab` selbst ergänzen)

## Wiederherstellung

```bash
# 1. Repo holen (SSH-Key bei GitHub hinterlegen oder HTTPS mit Token)
git clone git@github.com:renehacker/archlinux.git ~/archlinux

# 2. Als Benutzer rene ausführen (nicht als root!)
~/archlinux/install.sh

# 3. Neu starten
reboot
```

Das Skript:
1. aktiviert bei Bedarf `multilib` (`pacman.conf`/`mirrorlist` aus dem Repo) und installiert die offiziellen Pakete aus `packages/explicit-native.txt` (AUR-Pakete nur mit `--with-aur` und vorhandenem `paru`)
2. kopiert `home/` nach `$HOME`, setzt Skripte ausführbar, legt die XDG-User-Ordner nach `user-dirs.dirs` an und erzeugt einen neuen Noctalia-Storage-Key
3. kopiert die Systemdateien mit `.bak-<Zeitstempel>`-Backups, passt Benutzername in Autologin/Sudoers an, ergänzt Kernel-Parameter in den vorhandenen systemd-boot-Einträgen, trägt `/mnt/spiele`/`/mnt/daten` in `/etc/fstab` ein, aktiviert Dienste (inkl. NetworkManager) und wendet sysctl/udev an
4. installiert MacOS-Like-Light vom gepinnten Commit und setzt Icon-/Cursor-Theme
5. initialisiert Waydroid (Images per OTA-Download), kopiert `waydroid.cfg` + Tastaturlayout und deaktiviert den Container-Dienst (Start bei Bedarf per `SUPER+W`)

Optionen: `--skip-packages`, `--skip-system`, `--skip-icons`, `--skip-waydroid`, `--with-aur`, `-h`.

> **Hinweis:** Nach dem ersten Waydroid-Start dessen Desktop-Shortcuts erzeugen lassen, dann einmal
> `~/.local/bin/waydroid-icons-sync && ~/.local/bin/macos-like refresh` ausführen, damit die Android-Apps MacOS-Like-Tiles bekommen.

## Nach dem Restore manuell

1. **SSH-Key** neu erzeugen und bei GitHub hinzufügen:
   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N "" -C "rene@archlinux"
   cat ~/.ssh/id_ed25519.pub
   ```
2. **AUR-Pakete** (`google-chrome`, `paru`):
   ```bash
   git clone https://aur.archlinux.org/paru.git /tmp/paru && cd /tmp/paru && makepkg -si
   paru -S google-chrome
   ```
3. **browse** installieren: `curl -fsSL https://opencode.ai/browse/install | bash`
4. **Logins:** Chrome, Steam (Library `/mnt/spiele/SteamLibrary`), Noctalia-Plugin-API-Key, Waydroid Play Store (ggf. Android-ID auf google.com/android/uncertified registrieren)
5. **Wallpapers** nach `~/Bilder/Wallpapers` kopieren (z. B. von `/mnt/daten/Wallpapers`)
6. **Noctalia:** Einstellungen prüfen (Wallpaper-Pfad, Standort, Plugin-Key); Lockscreen wird nicht benötigt; Secret-Service-Keyring ist bewusst nicht installiert
7. **Waydroid:** einmal `SUPER+W` starten; danach Icons refreshen (siehe oben); `sudo waydroid shell settings put global private_dns_mode off`
8. **GitHub CLI + MCP:** `gh auth login` (Browser-Login) und den GitHub-MCP-Server nach `~/.local/bin/github-mcp-server` holen:
   ```bash
   curl -fsSL https://github.com/github/github-mcp-server/releases/latest/download/github-mcp-server_Linux_x86_64.tar.gz \
     | tar -xz -O github-mcp-server > ~/.local/bin/github-mcp-server
   chmod +x ~/.local/bin/github-mcp-server
   ```

## Snapshot aktualisieren

```bash
~/archlinux/sync.sh
```

Kopiert die oben genannten Dateien neu aus dem laufenden System (ohne Secrets), aktualisiert Paketlisten, Meta-Daten und pushed den Commit. `--no-push` verhindert das Pushen.

## Konfigurationshighlights

- **Hyprland:** AOC links (`DP-3`, 0x0, 143,91 Hz), BenQ rechts (`DP-1`, 2560x0, 144,01 Hz), 10-bit, VRR aus, Direct Scanout 0; Gaps 2, Border 1, Blur/Schatten aus, nur Workspace-Animation (`slidevert`); `SUPER+W` Waydroid, `SUPER+ALT+Mausrad` Fenster mitnehmen; Steam-Spiele auf Workspace 5 (auch native via `steam-workspace.py`); Apps auf WS 1/2/4/5
- **UWSM:** Autologin tty1 → Hyprland, `uwsm/env` mit Qt/GDK/Electron/Mesa-Variablen, Apps als systemd-Scopes
- **Audio:** HDMI-Sink nie suspendiert (verhindert 2–3 s Audio-Delay), PipeWire 48 kHz/512
- **Gaming:** `scx_lavd --performance`, Governor/EPP `performance`, `processor.max_cstate=1`, `mitigations=off`, `nowatchdog`, `iommu=pt`, `pcie_aspm=off`, NVMe-APST aus, LACT mit −85 mV + Lüfterkurve, `ntsync`, BBR/fq, zram 8 GB, XFS `noatime`, I/O-Scheduler je Laufwerk, `vm.max_map_count` für Spiele
- **Noctalia:** systemd-User-Service, dateibasierter Storage-Key, Apps als systemd-Services, `noctalia-no-anim`/Blur-Regeln
- **Icons:** MacOS-Like-Light, Kitty-Kachel dunkel, Waydroid-Apps als MacOS-Tiles
