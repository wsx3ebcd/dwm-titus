#!/bin/sh
# dwm-greeter-theme writes a palette and a PNG, and a bad themes file leaves them alone.
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"$repo/scripts/dwm-greeter-theme" --themes "$repo/config/themes.toml" --out "$tmp"
grep -q '^@define-color login_accent #' "$tmp/theme.css"
head -c 8 "$tmp/bg.png" | od -An -c | grep -q 'P   N   G'
before=$(sha256sum "$tmp/theme.css")
echo 'not toml [' >"$tmp/bad.toml"
"$repo/scripts/dwm-greeter-theme" --themes "$tmp/bad.toml" --out "$tmp" 2>/dev/null
[ "$before" = "$(sha256sum "$tmp/theme.css")" ]
echo "greeter theme: ok"
