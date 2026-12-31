# Patched lightdm-gtk-greeter (avatar on top)

`avatar-on-top.patch` edits `src/lightdm-gtk-greeter.glade` (lightdm-gtk 2.0.8):
the user photo keeps row 0, and the user picker, username entry and password
entry move to rows 1-3 of the same single column. The greeter has no layout
option and embeds this file at build time, so it needs a rebuilt package.

Rebuild (unprivileged, after the build deps are installed):

    make -C lightdm build-greeter

Build deps (Fedora): rpm-build, then `sudo dnf builddep lightdm-gtk` (gcc,
make, intltool, gettext, xfce4-dev-tools, gtk3-devel, lightdm-gobject-devel,
gobject-introspection-devel, ...).

The built package has release `...dwm1`. Pin it so updates keep it:
`sudo dnf versionlock add lightdm-gtk`. Remove the lock to take stock updates,
then rebuild when lightdm-gtk changes. Personal build: dev only, never upstream.

`look.patch` also sets the password entry `invisible_char` to U+2B24 (a big
circle), so dots are large at a normal font size and the "Password" hint (drawn
in the entry font, only while the field is unfocused) stays normal size. A
greeter built without it still logs in, with small dots.

`menubar.patch` edits `src/greetermenubar.c`: it mirrors the pointer into the
:hover state of the bottom-bar items (GTK only does that while a menu is open),
and skips the first draw before allocation (a "negative dimensions" warning).
