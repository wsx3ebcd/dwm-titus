#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HELPER="$ROOT_DIR/scripts/dwm-display-profile"
BASH_BIN="${BASH:-/usr/bin/bash}"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin" "$work/profiles"

cat >"$work/profiles/desk.conf" <<'PROFILE'
# primary monitor
HDMI-1 --primary --mode 2560x1440 --rate 144

# disabled monitor
DP-1 --off
PROFILE

cat >"$work/bin/xrandr" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "--query" ]; then
	printf '%s\n' "HDMI-1 connected primary 2560x1440+0+0"
	exit 0
fi
printf '%s\n' "$*" >"$DWM_XRANDR_OUT"
SCRIPT
chmod +x "$work/bin/xrandr"

env_common=(
	DWM_DISPLAY_PROFILE_DIR="$work/profiles"
	DWM_XRANDR_OUT="$work/xrandr"
	HOME="$work/home"
	PATH="$work/bin:/usr/bin:/bin"
	DISPLAY=
)

mkdir -p "$work/home"

env "${env_common[@]}" "$BASH_BIN" "$HELPER" dir >"$work/dir"
grep -Fqx "$work/profiles" "$work/dir"

env "${env_common[@]}" "$BASH_BIN" "$HELPER" list >"$work/list"
grep -Fqx "desk" "$work/list"

env "${env_common[@]}" "$BASH_BIN" "$HELPER" apply desk
grep -Fqx -- "--output HDMI-1 --primary --mode 2560x1440 --rate 144 --output DP-1 --off" "$work/xrandr"

env "${env_common[@]}" "$BASH_BIN" "$HELPER" current >"$work/current"
grep -Fqx "HDMI-1 connected primary 2560x1440+0+0" "$work/current"

if env "${env_common[@]}" "$BASH_BIN" "$HELPER" apply ../bad 2>"$work/err"; then
	echo "invalid profile name was accepted" >&2
	exit 1
fi
grep -Fq "invalid profile name" "$work/err"

# Per-machine scale: auto DPI from the physical size, sidecar override, cursor size.
scale="$work/home/.config/dwm-titus/display-scale.Xresources"
env "${env_common[@]}" XDG_CONFIG_HOME="$work/home/.config" "$BASH_BIN" "$HELPER" apply desk
grep -Fqx "Xft.dpi: 96" "$scale"
if grep -q Xcursor "$scale"; then exit 1; fi

cat >"$work/bin/xrandr" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "--query" ]; then
	if [ -n "$DWM_FAKE_MM" ]; then
		printf '%s\n' "$DWM_FAKE_MM"
	fi
	exit 0
fi
SCRIPT
env "${env_common[@]}" DWM_FAKE_MM="eDP-1 connected primary 1920x1080+0+0 (normal) 309mm x 174mm" \
	"$BASH_BIN" "$HELPER" dpi >"$work/dpi"
grep -Fqx 120 "$work/dpi"
env "${env_common[@]}" DWM_FAKE_MM="DP-0 connected primary 1920x1080+0+0 (normal) 602mm x 343mm" \
	"$BASH_BIN" "$HELPER" dpi >"$work/dpi"
grep -Fqx 96 "$work/dpi"

printf 'dpi=110\ncursor-size=24\n' >"$work/profiles/desk.scale"
env "${env_common[@]}" XDG_CONFIG_HOME="$work/home/.config" DWM_FAKE_MM="DP-0 connected primary 1920x1080+0+0 (normal) 602mm x 343mm" \
	"$BASH_BIN" "$HELPER" apply desk
grep -Fqx "Xft.dpi: 110" "$scale"
grep -Fqx "Xcursor.size: 24" "$scale"

# init: profile from the internal panel, DPI 120 for 344 mm, persisted at login.
mkdir -p "$work/ip/profiles"
cat >"$work/bin/xrandr" <<'SCRIPT'
#!/bin/sh
if [ "$1" = "--query" ]; then
	cat <<'OUT'
Screen 0: minimum 320 x 200, current 1920 x 1080, maximum 16384 x 16384
eDP-1 connected primary 1920x1080+0+0 (normal left) 344mm x 194mm
   1920x1080    144.00*+  60.01
   1680x1050     59.95
HDMI-1 disconnected (normal left)
OUT
	exit 0
fi
printf '%s\n' "$*" >"$DWM_XRANDR_OUT"
SCRIPT
ip_env=(
	DWM_DISPLAY_PROFILE_DIR="$work/ip/profiles"
	DWM_XRANDR_OUT="$work/ip/xrandr"
	HOME="$work/ip/home"
	DWM_XRESOURCES="$work/ip/home/.Xresources"
	XDG_CONFIG_HOME="$work/ip/home/.config"
	PATH="$work/bin:/usr/bin:/bin"
	DISPLAY=
)
mkdir -p "$work/ip/home"
printf 'Xft.antialias: 1\n# BEGIN dwm-display-profile\nXft.dpi: 1\n# END dwm-display-profile\n' >"$work/ip/home/.Xresources"
for _ in 1 2; do env "${ip_env[@]}" "$BASH_BIN" "$HELPER" init laptop >/dev/null; done
grep -Fqx "eDP-1 --primary --mode 1920x1080 --rate 144.00" "$work/ip/profiles/laptop.conf"
grep -Fqx "dpi=120" "$work/ip/profiles/laptop.scale"
grep -Fqx -- "--output eDP-1 --primary --mode 1920x1080 --rate 144.00" "$work/ip/xrandr"
grep -Fqx "Xft.dpi: 120" "$work/ip/home/.Xresources"
grep -Fqx "Xcursor.size: 32" "$work/ip/home/.Xresources"
grep -Fqx "Xft.antialias: 1" "$work/ip/home/.Xresources"
test "$(grep -c 'BEGIN dwm-display-profile' "$work/ip/home/.Xresources")" = 1
grep -Fqx "Exec=dwm-display-profile apply laptop" "$work/ip/home/.config/autostart/dwm-display-profile.desktop"
