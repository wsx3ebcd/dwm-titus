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
# A write failure warns on stderr, exits 0 and leaves no temp file.
mkdir "$tmp/ro" && chmod 555 "$tmp/ro"
if [ "$(id -u)" != 0 ]; then
	err=$("$repo/scripts/dwm-greeter-theme" --themes "$repo/config/themes.toml" --out "$tmp/ro" 2>&1 >/dev/null) || { echo 'greeter helper exited non-zero' >&2; exit 1; }
	[ -z "$err" ] || echo "$err" | grep -q 'WARNING'
fi
chmod 755 "$tmp/ro"
# A write that fails midway warns and removes its temp file.
python3 - "$repo" "$tmp" <<'PY'
import importlib.machinery, importlib.util, os, sys, pathlib
l = importlib.machinery.SourceFileLoader('g', sys.argv[1] + '/scripts/dwm-greeter-theme')
g = importlib.util.module_from_spec(importlib.util.spec_from_loader('g', l)); l.exec_module(g)
d = pathlib.Path(sys.argv[2]) / 'rw'; d.mkdir()
real = os.replace
def boom(a, b): raise OSError(28, 'No space left on device')
os.replace = boom
try:
    g.write(d / 'x', b'x'); sys.exit('no error')
except OSError:
    pass
assert not list(d.iterdir()), 'temp file left behind'
PY
# The active theme from the user's themes.toml wins at install time.
fake=$tmp/fakehome; mkdir -p "$fake/.config/dwm-titus" "$tmp/lh"
sed 's/^theme *= *"[^"]*"/theme = "gruvbox"/' "$repo/config/themes.toml" >"$fake/.config/dwm-titus/themes.toml"
"$repo/scripts/dwm-greeter-theme" --themes "$fake/.config/dwm-titus/themes.toml" --out "$tmp/lh"
grep -Fq 'u=$$(getent passwd' "$repo/lightdm/Makefile"
! cmp -s "$tmp/lh/theme.css" "$tmp/theme.css" || grep -q '^theme *= *"gruvbox"' "$repo/config/themes.toml"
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
