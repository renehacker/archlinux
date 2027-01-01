#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

# Autologin auf tty1: Hyprland über UWSM (systemd-User-Session) starten.
# Andere TTYs (Strg+Alt+F2 …) behalten den normalen Login.
# Eine bereits laufende grafische Session wird durch "may-start" nicht doppelt gestartet.
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && uwsm check may-start; then
    exec uwsm start hyprland.desktop
fi
