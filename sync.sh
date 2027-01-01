#!/usr/bin/env bash
# Aktualisiert den Snapshot in diesem Repo vom laufenden System und pusht ihn.
# Keine Secrets: Noctalia-API-Key wird geleert, service.json/SSH/Chrome/Waydroid-Daten bleiben draußen.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PUSH=1
[[ "${1:-}" == "--no-push" ]] && PUSH=0

cd "$REPO_DIR"

# Home-Dateien
cp -a ~/.bashrc ~/.bash_profile ~/.gitconfig home/
mkdir -p home/.config/hypr/modules home/.config/uwsm home/.config/systemd/user \
         home/.config/wireplumber/wireplumber.conf.d home/.config/pipewire/pipewire.conf.d \
         home/.config/pipewire/pipewire-pulse.conf.d home/.config/macos-like \
         home/.config/opencode home/.config/kitty/themes home/.config/gedit \
         home/.local/bin home/.local/state/noctalia
cp -a ~/.config/hypr/hyprland.lua ~/.config/hypr/noctalia.lua home/.config/hypr/
cp -a ~/.config/hypr/modules/*.lua home/.config/hypr/modules/
cp -a ~/.config/uwsm/env ~/.config/uwsm/env-hyprland home/.config/uwsm/
cp -a ~/.config/systemd/user/noctalia.service ~/.config/systemd/user/steam-workspace.service \
      ~/.config/systemd/user/waydroid-icons-sync.path ~/.config/systemd/user/waydroid-icons-sync.service home/.config/systemd/user/
cp -a ~/.config/wireplumber/wireplumber.conf.d/51-hdmi-no-suspend.conf home/.config/wireplumber/wireplumber.conf.d/
cp -a ~/.config/pipewire/pipewire.conf.d/20-quantum.conf home/.config/pipewire/pipewire.conf.d/
cp -a ~/.config/pipewire/pipewire-pulse.conf.d/20-quantum.conf home/.config/pipewire/pipewire-pulse.conf.d/
cp -a ~/.config/macos-like/keep-dark.conf ~/.config/macos-like/overrides.conf home/.config/macos-like/
cp -a ~/.config/opencode/AGENTS.md ~/.config/opencode/opencode.json home/.config/opencode/
cp -a ~/.config/kitty/kitty.conf home/.config/kitty/
cp -a ~/.config/kitty/themes/noctalia.conf home/.config/kitty/themes/ 2>/dev/null || true
cp -a ~/.config/gedit/accels home/.config/gedit/
cp -a ~/.config/mimeapps.list ~/.config/user-dirs.dirs home/.config/
cp -a ~/.config/user-dirs.locale home/.config/ 2>/dev/null || true
cp -a ~/.local/bin/waydroid-ctl ~/.local/bin/waydroid-icons-sync ~/.local/bin/steam-workspace.py home/.local/bin/
chmod +x home/.local/bin/waydroid-ctl home/.local/bin/waydroid-icons-sync home/.local/bin/steam-workspace.py

# Noctalia settings ohne API-Key
python3 - <<'PY'
import re
from pathlib import Path
src = Path.home()/".local/state/noctalia/settings.toml"
dst = Path.home()/"archlinux/home/.local/state/noctalia/settings.toml"
s = src.read_text()
s = re.sub(r'(?m)^api_key\s*=\s*".*"$', 'api_key = "" # Secret entfernt – bitte in Noctalia neu eintragen', s)
dst.write_text(s)
PY

# Systemdateien
for f in pacman.conf makepkg.conf sysctl.d/99-performance.conf udev/rules.d/60-ioschedulers.rules \
         modules-load.d/bbr.conf systemd/zram-generator.conf systemd/journald.conf.d/20-size.conf \
         systemd/system/getty@tty1.service.d/autologin.conf sudoers.d/90-passwordless-rene \
         scx_loader.toml lact/config.yaml locale.conf vconsole.conf hostname mkinitcpio.conf \
         NetworkManager/NetworkManager.conf pacman.d/mirrorlist; do
  mkdir -p "system/etc/$(dirname "$f")"
  sudo -n cat "/etc/$f" > "system/etc/$f"
done
sudo -n cat /etc/fstab > system/etc/fstab.reference
sudo -n cat /boot/loader/loader.conf > system/boot/loader/loader.conf
sudo -n cat /boot/loader/entries/*.conf > system/boot/loader/entries-linux-zen.conf.reference 2>/dev/null || true
printf '%s\n' zswap.enabled=0 amdgpu.ppfeaturemask=0xffffffff mitigations=off nowatchdog iommu=pt \
  cpufreq.default_governor=performance processor.max_cstate=1 pcie_aspm=off \
  nvme_core.default_ps_max_latency_us=0 quiet loglevel=3 > system/boot/kernel-params.txt
sudo -n cat /var/lib/waydroid/waydroid.cfg > waydroid/waydroid.cfg 2>/dev/null || true
sudo -n cat /var/lib/waydroid/overlay/system/usr/keylayout/wayland_keyboard.kl > waydroid/wayland_keyboard.kl 2>/dev/null || true

# Pakete / Meta
pacman -Qen | awk '{print $1}' | sort > packages/explicit-native.txt
pacman -Qem | awk '{print $1}' | sort > packages/explicit-foreign.txt
git -C ~/.local/share/macos-like rev-parse HEAD > meta/macos-like.commit 2>/dev/null || true
printf 'MacOS-Like-Light\n' > meta/theme

# Secret-Check vor dem Commit
if grep -rInE 'oc_sk_[A-Za-z0-9_-]{8,}|BEGIN (OPENSSH|RSA|EC|DSA) PRIVATE KEY|api_key\s*=\s*"[^" ]+' \
     home system waydroid packages meta >/dev/null 2>&1; then
  echo "FEHLER: Möglicher Secret-Fund im Repo – Commit abgebrochen." >&2
  grep -rInE 'oc_sk_[A-Za-z0-9_-]{8,}|BEGIN (OPENSSH|RSA|EC|DSA) PRIVATE KEY|api_key\s*=\s*"[^" ]+' \
     home system waydroid packages meta >&2 || true
  exit 1
fi

git add -A
if git diff --cached --quiet; then
  echo "Keine Änderungen."
  exit 0
fi
git commit -m "sync: $(date '+%Y-%m-%d %H:%M:%S')"
if (( PUSH )); then
  git push origin HEAD
  echo "Snapshot gepusht."
else
  echo "Snapshot committet (nicht gepusht – --no-push)."
fi
