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
# Every theme: text, bar, link, button text and menu hover read at >= 4.5.
python3 - "$repo" <<'PY'
import importlib.machinery, importlib.util, sys, tomllib
repo = sys.argv[1]
l = importlib.machinery.SourceFileLoader('g', repo + '/scripts/dwm-greeter-theme')
g = importlib.util.module_from_spec(importlib.util.spec_from_loader('g', l))
l.exec_module(g)
d = tomllib.loads(open(repo + '/config/themes.toml').read())
for n, t in d['theme'].items():
    p = g.palette(t)
    for a, b in (('fg', 'bg'), ('bar', 'bg'), ('link', 'bg'), ('onaccent', 'accent'),
                 ('onaccent', 'accent_hi'), ('fg', 'hover'), ('fg', 'field'), ('hint', 'bg')):
        c = g.contrast(p[a], p[b])
        assert c >= 4.5, '%s %s on %s = %.2f' % (n, a, b, c)
PY
echo "greeter theme: ok"
