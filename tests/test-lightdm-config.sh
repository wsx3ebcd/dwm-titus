#!/usr/bin/env bash
set -euo pipefail

repo=$(
	unset CDPATH
	cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd
)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fedora_stage="$work/fedora"

make -C "$repo/lightdm" --no-print-directory \
	DESTDIR="$fedora_stage" \
	LIGHTDM_SEAT_SECTION='Seat:*' \
	LIGHTDM_GREETER_SESSION=lightdm-gtk-greeter \
	LIGHTDM_SESSION_WRAPPER= \
	LIGHTDM_LOGIND_CHECK=true \
	install >/dev/null
cat >"$work/fedora.expected" <<'CONF'
[LightDM]
logind-check-graphical=true

[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=dwm
CONF
cmp -s "$work/fedora.expected" "$fedora_stage/etc/lightdm/lightdm.conf"

grep -Fqx 'xft-dpi=96' "$fedora_stage/etc/lightdm/slick-greeter.conf"
grep -Fqx 'activate-numlock=false' "$fedora_stage/etc/lightdm/slick-greeter.conf"

gtk_conf="$fedora_stage/etc/lightdm/lightdm-gtk-greeter.conf"
grep -Fqx 'theme-name=Dwm-login' "$gtk_conf"
grep -Fqx 'panel-position=bottom' "$gtk_conf"
grep -Fqx 'background=/usr/share/pixmaps/dwm-titus-bare.jpg' "$gtk_conf"
grep -Fqx 'default-user-image=/usr/share/pixmaps/dwm-titus-user.png' "$gtk_conf"
for f in \
	usr/share/pixmaps/dwm-titus-bare.jpg \
	usr/share/pixmaps/dwm-titus-user.png \
	usr/share/themes/Dwm-login/index.theme \
	usr/share/themes/Dwm-login/gtk-3.0/gtk.css \
	var/lib/lightdm/.config/gtk-3.0/gtk.css; do
	test -s "$fedora_stage/$f"
done
cmp -s "$fedora_stage/usr/share/themes/Dwm-login/gtk-3.0/gtk.css" \
	"$fedora_stage/var/lib/lightdm/.config/gtk-3.0/gtk.css"

printf 'LightDM config rendering: PASS\n'
