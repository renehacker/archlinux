#!/usr/bin/env python3
"""Verschiebt Steam-Spiel-Fenster automatisch auf Workspace 5.

Erkennt Spiele an den von Steam gesetzten Umgebungsvariablen
(SteamGameId / SteamAppId) im Prozess des Fensters. Das funktioniert für
Proton-Spiele UND native Linux-Spiele. Der Steam-Client selbst (class
"steam"/"steamwebhelper") wird ausgenommen.

Jedes Fenster wird nur einmal verschoben: verschiebst du ein Spiel danach
manuell auf einen anderen Workspace, bleibt es dort.

Läuft als systemd-User-Service unter UWSM (steam-workspace.service).
"""

import json
import subprocess
import sys
import time

TARGET_WS = 5
POLL_INTERVAL = 0.5
STEAM_CLIENT_CLASSES = {"steam", "steamwebhelper"}


def get_clients():
    try:
        out = subprocess.run(
            ["hyprctl", "-j", "clients"],
            capture_output=True,
            text=True,
            timeout=5,
            check=True,
        ).stdout
        return json.loads(out)
    except Exception as exc:  # noqa: BLE001
        print(f"steam-workspace: hyprctl clients failed: {exc}", file=sys.stderr, flush=True)
        return []


def read_environ(pid):
    """Liefert die Umgebung eines Prozesses oder None, wenn sie nicht lesbar ist."""
    if not pid or pid <= 0:
        return None
    try:
        with open(f"/proc/{pid}/environ", "rb") as fh:
            raw = fh.read()
    except OSError:
        return None
    env = {}
    for entry in raw.split(b"\0"):
        if b"=" in entry:
            key, value = entry.split(b"=", 1)
            env[key.decode(errors="replace")] = value.decode(errors="replace")
    return env


def is_steam_game(client, environ):
    """Prüft, ob ein Hyprland-Client ein von Steam gestartetes Spiel ist."""
    cls = client.get("class") or ""
    if cls.lower() in STEAM_CLIENT_CLASSES:
        return False
    if environ:
        for var in ("SteamGameId", "SteamAppId"):
            value = environ.get(var, "").strip()
            if value and value not in ("0", "Steam"):
                return True
    # Fallback für Proton-Spiele, falls die Umgebung nicht lesbar war
    if cls.startswith("steam_app_"):
        return True
    return False


def main():
    handled = set()
    print("steam-workspace: watching for Steam games -> workspace 5", flush=True)
    while True:
        clients = get_clients()
        alive = set()
        for client in clients:
            addr = client.get("address")
            if not addr:
                continue
            alive.add(addr)
            if addr in handled:
                continue

            cls = (client.get("class") or "").lower()
            if cls in STEAM_CLIENT_CLASSES:
                handled.add(addr)
                continue

            environ = read_environ(int(client.get("pid") or 0))
            if not is_steam_game(client, environ):
                # Umgebung nicht lesbar -> beim nächsten Durchlauf erneut versuchen
                if environ is None and not (client.get("class") or "").startswith("steam_app_"):
                    continue
                handled.add(addr)
                continue

            try:
                ws_id = int((client.get("workspace") or {}).get("id", 0))
            except (TypeError, ValueError):
                ws_id = 0

            if ws_id == TARGET_WS:
                handled.add(addr)
                continue

            # Hyprland 0.57 erwartet bei "hyprctl dispatch" Lua-Ausdrücke
            dispatch = (
                f"hl.dsp.window.move({{ workspace = {TARGET_WS}, window = 'address:{addr}' }})"
            )
            result = subprocess.run(
                ["hyprctl", "dispatch", dispatch],
                capture_output=True,
                text=True,
            )
            if result.returncode == 0 and result.stdout.strip() == "ok":
                handled.add(addr)
                print(
                    f"steam-workspace: moved {client.get('class') or '?'} ({addr}) to workspace {TARGET_WS}",
                    flush=True,
                )
            else:
                print(
                    f"steam-workspace: move failed for {addr}: {(result.stderr or result.stdout).strip()}",
                    file=sys.stderr,
                    flush=True,
                )

        # Aufgeräumte/alte Fensteradressen vergessen
        handled.intersection_update(alive)
        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    main()
