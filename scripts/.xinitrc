#!/bin/bash

# .xinitrc — only used when starting dwm via startx (not SDDM)
# All setup (DPMS, dbus env, services) is handled by autostart.sh

# Use the systemd user bus when it exists. A private bus from dbus-run-session
# splits the session in two: systemd services (keyring unlock, portals) and
# the desktop apps then see different D-Bus services, so the keyring stays
# locked for one side and apps keep asking to unlock it.
bus="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus"
if [ -S "$bus" ]; then
	export DBUS_SESSION_BUS_ADDRESS="unix:path=$bus"
	exec dwm
fi
exec dbus-run-session -- sh -c 'exec dwm'
