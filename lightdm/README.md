# LightDM GTK Greeter - dwm-titus

A minimal Fedora LightDM login screen: a static line pattern with film grain,
a small dwm logo top-left, a round user photo, pill fields and buttons, and a
bottom bar with host, session, clock and power. The background is one static
1920x1080 JPEG. No Web Greeter or custom greeter binary is used.

The Fedora installer uses `lightdm-gtk-greeter` (package `lightdm-gtk`).
`slick-greeter.conf` is still installed for systems that select Slick Greeter.

## Files

| File | Destination |
|------|-------------|
| `lightdm.conf` (rendered) | `/etc/lightdm/lightdm.conf` |
| `gtk-greeter.conf` | `/etc/lightdm/lightdm-gtk-greeter.conf` |
| `slick-greeter.conf` | `/etc/lightdm/slick-greeter.conf` |
| `dwm-titus-bare.jpg` | `/usr/share/pixmaps/dwm-titus-bare.jpg` |
| `dwm-titus-user.png` | `/usr/share/pixmaps/dwm-titus-user.png` |
| `themes/Dwm-login/` | `/usr/share/themes/Dwm-login/` |
| `themes/Dwm-login/gtk-3.0/gtk.css` | `/var/lib/lightdm/.config/gtk-3.0/gtk.css` |
| `wallpaper.jpg` | `/usr/share/pixmaps/dwm-titus.jpg` |

`lightdm-gtk-greeter` loads its own CSS above theme priority. The copy in the
greeter user's `~/.config/gtk-3.0/gtk.css` has user priority, so it wins.

## Theme following

The login colors and wallpaper follow the active dwm-titus theme.
`scripts/dwm-greeter-theme` (run at the end of `theme-apply.sh`, detached)
writes `theme.css` (palette `@define-color` names) and `bg.png` (mesh
gradient) to `/var/lib/lightdm/dwm-theme/`. That directory is owned by the
desktop user (made by `make install-greeter-theme`), so no privilege is used
on a theme change; the greeter only reads it. `gtk.css` imports `theme.css`.
If either file is missing or broken, GTK skips it: the built-in palette stays
and login keeps working (a missing `bg.png` gives a plain black background).
SELinux: files inherit `xdm_var_lib_t` from the directory; `install.sh` runs
`restorecon` on it. `greeter-patch/look.patch` (round photo, centered user
row, "Password" placeholder, no user tooltip) needs the patched RPM build.

## Install

The main `install.sh` handles this automatically. To apply manually:

```sh
sudo make install
sudo chown -R lightdm:lightdm /var/lib/lightdm/.config
```

To refresh only the login look:

```sh
sudo make install-greeter-theme
```

## Customisation

- **Colours and shape** - `themes/Dwm-login/gtk-3.0/gtk.css`
- **Line pattern, grain, logo** - `dwm-titus-bare.jpg` (built from
  `grain-256.png` and `dwm-logo.png`)
- **Fallback user photo** - `dwm-titus-user.png`
- **Clock** - `clock-format` in `gtk-greeter.conf`
- **Login position** - `position` in `gtk-greeter.conf`
- **Bottom bar items** - `indicators` in `gtk-greeter.conf`

The GTK greeter has no large centre clock; the time sits in the bottom bar.

## Screen lock

`light-locker` depends on `lightdm-gobject`, so `dnf remove lightdm ...` removes
it too. After any LightDM remove, reinstall or greeter swap, install it again in
the same transaction (`sudo dnf install -y lightdm lightdm-gtk light-locker`).
Prefer `dnf reinstall` over remove plus install.
