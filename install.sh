#!/usr/bin/env bash
# Wiederherstellungsskript für renehacker/archlinux
# Stellt Pakete, Home-Configs, Systemdateien, Dienste, Icons und Waydroid wieder her.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TS="$(date +%Y%m%d-%H%M%S)"
USER_NAME="$(id -un)"
HOME_DIR="$HOME"

SKIP_PACKAGES=0
SKIP_SYSTEM=0
SKIP_ICONS=0
SKIP_WAYDROID=0
WITH_AUR=0

usage() {
  cat <<'EOF'
Nutzung: ./install.sh [Optionen]

Optionen:
  --skip-packages   Keine Pakete installieren
  --skip-system     Keine /etc- und Boot-Dateien ändern
  --skip-icons      MacOS-Like-Icons nicht installieren
  --skip-waydroid   Waydroid nicht einrichten
  --with-aur        google-chrome über vorhandenes paru installieren (AUR!)
  -h, --help        Diese Hilfe

Das Skript als normaler Benutzer (nicht root) in einer Arch-Installation ausführen.
Nicht enthalten: Secrets, SSH-Keys, Chrome-/Steam-Profile, Waydroid-Images/-Daten,
Wallpapers, Steam-Spiele. Details in README.md.
EOF
}

while (($#)); do
  case "$1" in
    --skip-packages) SKIP_PACKAGES=1 ;;
    --skip-system)   SKIP_SYSTEM=1 ;;
    --skip-icons)    SKIP_ICONS=1 ;;
    --skip-waydroid) SKIP_WAYDROID=1 ;;
    --with-aur)      WITH_AUR=1 ;;
    -h|--help)       usage; exit 0 ;;
    *) echo "Unbekannte Option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '\n==> %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }

if [[ $EUID -eq 0 ]]; then
  echo "Bitte nicht als root ausführen – das Skript nutzt sudo selbst." >&2
  exit 1
fi

say "Wiederherstellung für Benutzer $USER_NAME (Home: $HOME_DIR)"

##############################################################################
# 1. Pakete
##############################################################################
if (( ! SKIP_PACKAGES )); then
  say "Installiere offizielle Pakete …"
  # pacman.conf früh übernehmen, damit multilib (steam, lib32-*) auf einer frischen Installation verfügbar ist
  if ! grep -qE '^\[multilib\]' /etc/pacman.conf 2>/dev/null; then
    note "multilib ist nicht aktiviert – übernehme pacman.conf + mirrorlist aus dem Repo …"
    [[ -e /etc/pacman.conf ]] && sudo cp -a /etc/pacman.conf "/etc/pacman.conf.bak-$TS"
    sudo install -D -m 644 "$REPO_DIR/system/etc/pacman.conf" /etc/pacman.conf
    sudo install -D -m 644 "$REPO_DIR/system/etc/pacman.d/mirrorlist" /etc/pacman.d/mirrorlist
    sudo pacman -Sy --noconfirm
  fi
  command -v rsync >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm rsync
  mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$REPO_DIR/packages/explicit-native.txt")
  note "${#pkgs[@]} explizite native Pakete"
  sudo pacman -S --needed --noconfirm "${pkgs[@]}"

  if [[ -s "$REPO_DIR/packages/explicit-foreign.txt" ]]; then
    note "Fremde/AUR-Pakete (nicht automatisch): $(tr '\n' ' ' < "$REPO_DIR/packages/explicit-foreign.txt")"
    if (( WITH_AUR )); then
      if command -v paru >/dev/null 2>&1; then
        say "Installiere AUR-Pakete über paru (--with-aur) …"
        while IFS= read -r p; do
          [[ -n "$p" ]] && paru -S --needed --noconfirm "$p"
        done < "$REPO_DIR/packages/explicit-foreign.txt"
      else
        note "paru ist nicht installiert – AUR-Pakete bitte manuell installieren (siehe README)."
      fi
    fi
  fi
fi

##############################################################################
# 2. Home-Configs
##############################################################################
say "Stelle Home-Configs wieder her …"
command -v rsync >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm rsync
rsync -a "$REPO_DIR/home/" "$HOME_DIR/"
chmod +x "$HOME_DIR/.local/bin/waydroid-ctl" "$HOME_DIR/.local/bin/waydroid-icons-sync" \
         "$HOME_DIR/.local/bin/steam-workspace.py"

if [[ "$HOME_DIR" != "/home/rene" ]]; then
  note "Passe /home/rene-Pfade an $HOME_DIR an …"
  grep -rIl --exclude-dir=__pycache__ '/home/rene' "$HOME_DIR/.config" "$HOME_DIR/.local/bin" \
       "$HOME_DIR/.local/state/noctalia" 2>/dev/null |
    while IFS= read -r f; do sed -i "s|/home/rene|$HOME_DIR|g" "$f"; done
fi

# XDG-User-Ordner aus ~/.config/user-dirs.dirs anlegen (z. B. Schreibtisch, Downloads, Dokumente)
if [[ -f "$HOME_DIR/.config/user-dirs.dirs" ]]; then
  while IFS= read -r line; do
    case "$line" in
      XDG_*_DIR=*)
        dir="${line#*=}"
        dir="${dir%\"}"
        dir="${dir#\"}"
        dir="${dir/\$HOME/$HOME_DIR}"
        if [[ -n "$dir" && "$dir" != "$HOME_DIR" ]]; then
          mkdir -p "$dir"
        fi
        ;;
    esac
  done < "$HOME_DIR/.config/user-dirs.dirs"
  command -v xdg-user-dirs-update >/dev/null 2>&1 && xdg-user-dirs-update >/dev/null 2>&1 || true
fi

# Noctalia-Schlüssel für dateibasierten Storage neu erzeugen (kein Secret im Repo)
if [[ ! -f "$HOME_DIR/.local/share/noctalia/storage.key" ]]; then
  mkdir -p "$HOME_DIR/.local/share/noctalia"
  python3 -c 'import secrets; print(secrets.token_hex(32))' > "$HOME_DIR/.local/share/noctalia/storage.key"
  chmod 600 "$HOME_DIR/.local/share/noctalia/storage.key"
  note "Neuer Noctalia-Storage-Key erzeugt."
fi

##############################################################################
# 3. Systemdateien /etc und Boot
##############################################################################
if (( ! SKIP_SYSTEM )); then
  say "Stelle Systemdateien wieder her (Backups mit .bak-$TS) …"

  backup_file() {
    local dest="$1"
    if [[ -e "$dest" ]]; then
      sudo cp -a "$dest" "$dest.bak-$TS"
    fi
    return 0
  }

  install_cfg() {
    local rel="$1" dest="/etc/$1" mode="${2:-644}"
    backup_file "$dest"
    sudo install -D -m "$mode" "$REPO_DIR/system/etc/$rel" "$dest"
  }

  for f in pacman.conf makepkg.conf sysctl.d/99-performance.conf \
           udev/rules.d/60-ioschedulers.rules modules-load.d/bbr.conf \
           systemd/zram-generator.conf systemd/journald.conf.d/20-size.conf \
           scx_loader.toml lact/config.yaml locale.conf vconsole.conf hostname \
           mkinitcpio.conf NetworkManager/NetworkManager.conf pacman.d/mirrorlist; do
    install_cfg "$f"
  done

  # Benutzername in autologin / sudoers anpassen
  tmp=$(mktemp)
  sed "s/\\brene\\b/$USER_NAME/g" "$REPO_DIR/system/etc/systemd/system/getty@tty1.service.d/autologin.conf" > "$tmp"
  backup_file /etc/systemd/system/getty@tty1.service.d/autologin.conf
  sudo install -D -m 644 "$tmp" /etc/systemd/system/getty@tty1.service.d/autologin.conf
  sed "s/\\brene\\b/$USER_NAME/g" "$REPO_DIR/system/etc/sudoers.d/90-passwordless-rene" > "$tmp"
  backup_file "/etc/sudoers.d/90-passwordless-$USER_NAME"
  sudo install -D -m 440 "$tmp" "/etc/sudoers.d/90-passwordless-$USER_NAME"
  rm -f "$tmp"
  sudo visudo -c

  # systemd-boot loader.conf
  if sudo test -d /boot/loader; then
    backup_file /boot/loader/loader.conf
    sudo install -D -m 644 "$REPO_DIR/system/boot/loader/loader.conf" /boot/loader/loader.conf
  fi

  # Kernel-Parameter an alle vorhandenen Boot-Einträge anhängen (root=/cryptdevice= bleibt erhalten)
  if sudo test -d /boot/loader/entries; then
    while IFS= read -r entry; do
      [[ -n "$entry" ]] || continue
      tmp=$(mktemp)
      sudo cat "$entry" > "$tmp"
      python3 - "$tmp" "$REPO_DIR/system/boot/kernel-params.txt" <<'PY'
import sys
path, params_file = sys.argv[1], sys.argv[2]
params = [l.strip() for l in open(params_file) if l.strip() and not l.lstrip().startswith('#')]
text = open(path).read()
lines = text.splitlines()
for i, line in enumerate(lines):
    if line.startswith('options '):
        toks = line.split()
        keys = {t.split('=', 1)[0] for t in toks[1:]}
        for p in params:
            k = p.split('=', 1)[0]
            if p not in toks and k not in keys:
                toks.append(p)
                keys.add(k)
        lines[i] = ' '.join(toks)
        break
open(path, 'w').write('\n'.join(lines) + '\n')
PY
      if ! sudo cmp -s "$tmp" "$entry"; then
        backup_file "$entry"
        sudo install -m 600 "$tmp" "$entry"
        note "Kernel-Parameter ergänzt: $entry"
      fi
      rm -f "$tmp"
    done < <(sudo find /boot/loader/entries -maxdepth 1 -type f -name '*.conf' | sort)
  else
    note "Kein /boot/loader/entries gefunden – Kernel-Parameter bitte manuell setzen:"
    note "$(tr '\n' ' ' < "$REPO_DIR/system/boot/kernel-params.txt")"
  fi

  # Datenplatten anhand der Labels finden und in fstab eintragen
  add_data_mount() {
    local label="$1" mount="$2" dev uuid fstype opts
    dev="$(sudo blkid -L "$label" 2>/dev/null || true)"
    if [[ -z "$dev" ]]; then
      note "Datenträger mit Label '$label' nicht gefunden – $mount später manuell in /etc/fstab eintragen."
      return 0
    fi
    uuid="$(sudo blkid -s UUID -o value "$dev" 2>/dev/null || true)"
    fstype="$(sudo blkid -s TYPE -o value "$dev" 2>/dev/null || true)"
    if [[ -z "$uuid" || -z "$fstype" ]]; then
      note "UUID/Dateisystem für '$label' ($dev) nicht ermittelbar – bitte manuell in /etc/fstab eintragen."
      return 0
    fi
    if ! grep -q "UUID=$uuid" /etc/fstab; then
      backup_file /etc/fstab
      sudo mkdir -p "$mount"
      case "$fstype" in
        xfs)
          opts="rw,noatime,logbufs=8,logbsize=32k,noquota,nofail,x-systemd.device-timeout=10s" ;;
        ntfs)
          fstype="ntfs3"
          opts="rw,noatime,uid=$(id -u),gid=$(id -g),nofail,x-systemd.device-timeout=10s" ;;
        *)
          opts="rw,noatime,nofail,x-systemd.device-timeout=10s" ;;
      esac
      printf 'UUID=%s\t%s\t%s\t%s\t0 0\n' "$uuid" "$mount" "$fstype" "$opts" | sudo tee -a /etc/fstab >/dev/null
      note "fstab-Eintrag ergänzt: $mount ($uuid, $fstype)"
    fi
  }
  add_data_mount Spiele /mnt/spiele
  add_data_mount Daten  /mnt/daten

  # Dienste
  sudo systemctl daemon-reload
  for unit in NetworkManager.service lactd.service rtkit-daemon.service scx_loader.service paccache.timer fstrim.timer; do
    sudo systemctl enable --now "$unit" 2>/dev/null || sudo systemctl enable "$unit" 2>/dev/null || true
  done
  sudo systemctl disable NetworkManager-wait-online.service >/dev/null 2>&1 || true
  sudo sysctl --system >/dev/null 2>&1 || true
  sudo udevadm control --reload-rules || true
  sudo modprobe bbr 2>/dev/null || true
  [[ -f /etc/mkinitcpio.conf ]] && sudo mkinitcpio -P >/dev/null 2>&1 || true

  # User-Dienste (UWSM)
  if systemctl --user show-environment >/dev/null 2>&1; then
    systemctl --user daemon-reload || true
    systemctl --user enable noctalia.service steam-workspace.service waydroid-icons-sync.path 2>/dev/null || \
      note "User-Dienste konnten nicht automatisch aktiviert werden – bitte nach dem Login ausführen: systemctl --user enable noctalia.service steam-workspace.service waydroid-icons-sync.path"
  else
    note "Keine User-Systemd-Session aktiv – User-Dienste nach dem Login aktivieren (siehe README)."
  fi
fi

##############################################################################
# 4. MacOS-Like Icons
##############################################################################
if (( ! SKIP_ICONS )); then
  say "Installiere MacOS-Like Icons (gepinnt) …"
  if [[ ! -d "$HOME_DIR/.local/share/macos-like/.git" ]]; then
    git clone https://github.com/Scrimas/MacOS-Like.git "$HOME_DIR/.local/share/macos-like"
  fi
  commit="$(cat "$REPO_DIR/meta/macos-like.commit")"
  if git -C "$HOME_DIR/.local/share/macos-like" cat-file -e "$commit^{commit}" 2>/dev/null; then
    git -C "$HOME_DIR/.local/share/macos-like" checkout -q "$commit"
  else
    note "Gepinnter MacOS-Like-Commit $commit nicht gefunden – nutze aktuellen Stand."
  fi
  bash "$HOME_DIR/.local/share/macos-like/install.sh" --light --yes

  if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface icon-theme 'MacOS-Like-Light' || true
    gsettings set org.gnome.desktop.interface cursor-theme 'MacOS-Like-Light' || true
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' || true
  fi
fi

##############################################################################
# 5. Waydroid
##############################################################################
if (( ! SKIP_WAYDROID )); then
  if command -v waydroid >/dev/null 2>&1; then
    say "Richte Waydroid ein (Images werden bei Bedarf heruntergeladen, ca. 1,8 GB) …"
    if [[ ! -f /var/lib/waydroid/images/system.img ]]; then
      sudo waydroid init -f \
        -c https://waydroid-atv.github.io/ota/a17-qpr0/system \
        -v https://waydroid-atv.github.io/ota/a17-qpr0/vendor \
        -r lineage -s GAPPS
    fi
    sudo cp "$REPO_DIR/waydroid/waydroid.cfg" /var/lib/waydroid/waydroid.cfg
    sudo waydroid upgrade -o
    sudo install -D -m 644 "$REPO_DIR/waydroid/wayland_keyboard.kl" \
      /var/lib/waydroid/overlay/system/usr/keylayout/wayland_keyboard.kl
    sudo systemctl disable --now waydroid-container.service >/dev/null 2>&1 || true

    note "Waydroid einmal mit SUPER+W starten (Android bootet), danach ausführen:"
    note "  ~/.local/bin/waydroid-icons-sync && ~/.local/bin/macos-like refresh"
    note "  sudo waydroid shell settings put global private_dns_mode off"
  else
    note "waydroid ist nicht installiert (Paketliste übersprungen?) – Schritt ausgelassen."
  fi
fi

cat <<EOF

==> Wiederherstellung abgeschlossen!

Noch manuell / nach Neustart:
  1. Neu starten (Kernel-Parameter, scx_lavd, zram, Autologin, Udev-Regeln).
  2. GitHub-SSH-Key neu erzeugen und bei GitHub hinterlegen (nicht im Repo).
     ssh-keygen -t ed25519; cat ~/.ssh/id_ed25519.pub
  3. AUR-Pakete (nicht automatisch): paru und google-chrome.
     Anleitung in README.md (Abschnitt „AUR-Pakete“).
  4. OpenCode browse installieren:
     curl -fsSL https://opencode.ai/browse/install | bash
  5. Chrome-/Steam-/Waydroid-Play-Store-Logins; Steam-Library /mnt/spiele/SteamLibrary.
  6. Noctalia-Plugin-API-Key und ggf. Standort in Noctalia neu eintragen.
  7. Wallpapers nach ~/Bilder/Wallpapers kopieren (nicht im Repo, ~1,3 GB).
  8. Waydroid: einmal starten, dann wie oben Icons refreshen.
  9. GitHub: gh auth login; github-mcp-server nach ~/.local/bin installieren (siehe README).
EOF
