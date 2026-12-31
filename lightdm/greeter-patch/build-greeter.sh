#!/usr/bin/env bash
# Build a patched lightdm-gtk RPM (avatar on top) in a user-owned tree.
# Runs unprivileged. Needs: rpm-build, dnf-plugins-core, and the build deps
# (see README.md). Output: $TOPDIR/RPMS/<arch>/lightdm-gtk-*.rpm
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
topdir=${TOPDIR:-$HOME/rpmbuild-dwm-greeter}
ver=$(rpm -q --qf '%{VERSION}-%{RELEASE}' lightdm-gtk)
stock=${ver%.dwm*}
srpm=lightdm-gtk-$stock.src.rpm

mkdir -p "$topdir"/{SOURCES,SPECS,SRPMS,RPMS,BUILD,BUILDROOT}
cd "$topdir/SRPMS"
[ -f "$srpm" ] || dnf download --source "lightdm-gtk-$stock"
rpm -i --define "_topdir $topdir" "$srpm"

cp "$here/avatar-on-top.patch" "$here/look.patch" "$here/menubar.patch" "$topdir/SOURCES/"
spec=$topdir/SPECS/lightdm-gtk.spec
# Patch3 is applied by %autosetup. Release gets .dwm1 so the stock package
# never looks newer than ours at the same version.
sed -i \
	-e 's/^Release:\( *\)\([0-9]*\)%{?dist}/Release:\1\2%{?dist}.dwm1/' \
	-e '/^Patch2:/a Patch3:         avatar-on-top.patch\nPatch4:         look.patch\nPatch5:         menubar.patch' \
	"$spec"
grep -q '^Patch3: *avatar-on-top.patch' "$spec"
grep -q '^Patch4: *look.patch' "$spec"
grep -q '^Patch5: *menubar.patch' "$spec"
grep -q '^Release:.*dwm1' "$spec"

rpmbuild --define "_topdir $topdir" -bb "$spec"
find "$topdir/RPMS" -name 'lightdm-gtk-*.rpm' ! -name '*debug*' -print
