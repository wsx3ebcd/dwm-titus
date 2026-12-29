#!/usr/bin/env bash
set -euo pipefail
# dwm-session must run the dwm beside it, not a stale dwm earlier in PATH.
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
mkdir -p "$W/prefix/bin" "$W/stale" "$W/home"
cp "$REPO_DIR/scripts/dwm-session" "$W/prefix/bin/dwm-session"
printf '#!/bin/sh\necho prefix\n' >"$W/prefix/bin/dwm"
printf '#!/bin/sh\necho stale\n' >"$W/stale/dwm"
chmod 755 "$W/prefix/bin/dwm-session" "$W/prefix/bin/dwm" "$W/stale/dwm"
out=$(HOME="$W/home" XDG_RUNTIME_DIR="$W" PATH="$W/stale:/usr/bin:/bin" "$W/prefix/bin/dwm-session")
[ "$out" = prefix ] || {
	echo "FAIL: dwm-session ran '$out', want prefix" >&2
	exit 1
}
# Without a dwm beside it, PATH is still used.
rm "$W/prefix/bin/dwm"
out=$(HOME="$W/home" XDG_RUNTIME_DIR="$W" PATH="$W/stale:/usr/bin:/bin" "$W/prefix/bin/dwm-session")
[ "$out" = stale ] || {
	echo "FAIL: PATH fallback ran '$out'" >&2
	exit 1
}
echo "session dwm path ok"
