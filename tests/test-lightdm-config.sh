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
grep -Fqx 'indicators=~host;~spacer;~session;~clock;~power' "$gtk_conf"
grep -Fqx 'clock-format=%-I:%M %p  ·  %a %d %b' "$gtk_conf"
grep -Fqx 'background=/var/lib/lightdm/dwm-theme/bg.png' "$gtk_conf"
grep -Fqx 'default-user-image=/var/lib/lightdm/dwm-theme/avatar.png' "$gtk_conf"
for f in \
	usr/share/pixmaps/dwm-titus-bare.jpg \
	usr/share/pixmaps/dwm-default-user.png \
	usr/share/themes/Dwm-login/index.theme \
	usr/share/themes/Dwm-login/gtk-3.0/gtk.css \
	var/lib/lightdm/.config/gtk-3.0/gtk.css; do
	test -s "$fedora_stage/$f"
done
cmp -s "$fedora_stage/usr/share/themes/Dwm-login/gtk-3.0/gtk.css" \
	"$fedora_stage/var/lib/lightdm/.config/gtk-3.0/gtk.css"

css="$fedora_stage/usr/share/themes/Dwm-login/gtk-3.0/gtk.css"
# Bottom bar items must be plain: no pill radius, no border.
bar=$(awk '/^\/\* Bottom bar/,/^\/\* Popup menus/' "$css")
test -n "$bar"
grep -Fq 'border-radius: 999px' <<<"$bar" && exit 1
grep -Fq 'rgba(17, 25, 35' <<<"$bar" && exit 1
grep -Fq 'menu separator' "$css"
grep -Fq '#panel_window menubar > separator,' "$css"
# Every user state is pinned: photo, name row, both entries, button.
for id in '#user_image_border' '#user_combobox' '#username_entry' '#password_entry' '#login_button'; do
	grep -Fq "$id" "$css"
done
grep -Fq 'font-size: 26px' "$css"
grep -Fq 'font-size: 24px' "$css"
grep -Fq '@define-color placeholder_text_color @login_hint' "$css"
grep -Fq '#password_entry:hover' "$css"
grep -Fq '#login_box #login_button:backdrop' "$css"
grep -Fq '#login_box #cancel_button:backdrop' "$css"
grep -Fq '#greeter_infobar' "$css"
grep -Fq '#user_combobox button:hover' "$css"
grep -Fq '#user_combobox menu menuitem' "$css"
grep -Fq 'min-height: 52px' "$css"
grep -Fq '#login_box #cancel_button' "$css"
grep -Fq 'border-bottom: 2px solid @login_border' "$css"
# Photo is not a default; only install-user-avatar places it.
test ! -e "$fedora_stage/usr/share/pixmaps/dwm-titus-user.png"
make -C "$repo/lightdm" --no-print-directory DESTDIR="$work/av" USER=rahul install-user-avatar >/dev/null
test -s "$work/av/var/lib/AccountsService/icons/rahul"
grep -Fqx 'Icon=/var/lib/AccountsService/icons/rahul' "$work/av/var/lib/AccountsService/users/rahul"
make -C "$repo/lightdm" --no-print-directory DESTDIR="$work/av" USER=rahul install-user-avatar >/dev/null
test "$(grep -c '^Icon=' "$work/av/var/lib/AccountsService/users/rahul")" = 1

# Greeter patch: avatar gets its own row, everything else moves to column 0.
patch_file="$repo/lightdm/greeter-patch/avatar-on-top.patch"
grep -Fq '+                    <property name="top_attach">3</property>' "$patch_file"
bash -n "$repo/lightdm/greeter-patch/build-greeter.sh"

# install-app-themes and uninstall-files must spare the greeter theme Dwm-login.
if grep -Fq 'rm -rf "${DESTDIR}${DATADIR}/themes/"Dwm-*' "$repo/Makefile"; then
	echo 'Makefile removes Dwm-login with Dwm-*' >&2
	exit 1
fi
grep -Fq 'Dwm-login ] || rm -rf' "$repo/Makefile"
grep -Fq 'Patch5: *menubar.patch' "$repo/lightdm/greeter-patch/build-greeter.sh"

# The patched greeter RPM is pinned so a Fedora update cannot replace it.
grep -Fq 'dnf versionlock add lightdm-gtk' "$repo/install.sh"

printf 'LightDM config rendering: PASS\n'
