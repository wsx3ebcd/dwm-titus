#!/usr/bin/env bash
set -euo pipefail
# make check-session must fail when a dwm*.desktop Exec target is missing.
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
mkdir -p "$W/usr/share/xsessions" "$W/usr/bin"
printf '[Desktop Entry]\nExec=/usr/bin/dwm-session\n' >"$W/usr/share/xsessions/dwm.desktop"
run() { make -s -C "$REPO_DIR" check-session DESTDIR="$W" XSESSIONSDIR=/usr/share/xsessions; }
if run 2>"$W/err"; then echo "FAIL: missing target passed" >&2; exit 1; fi
grep -q 'missing or not executable' "$W/err"
printf '#!/bin/sh\n' >"$W/usr/bin/dwm-session"
if run 2>/dev/null; then echo "FAIL: not-executable target passed" >&2; exit 1; fi
chmod 755 "$W/usr/bin/dwm-session"
run >/dev/null
# A relative Exec resolves under PREFIX/bin.
printf '[Desktop Entry]\nExec=dwm-session --x\n' >"$W/usr/share/xsessions/dwm.desktop"
make -s -C "$REPO_DIR" check-session DESTDIR="$W" PREFIX=/usr XSESSIONSDIR=/usr/share/xsessions >/dev/null
rm "$W/usr/bin/dwm-session"
if make -s -C "$REPO_DIR" check-session DESTDIR="$W" PREFIX=/usr XSESSIONSDIR=/usr/share/xsessions 2>/dev/null; then
	echo "FAIL: missing relative target passed" >&2; exit 1
fi
echo "session target check ok"
