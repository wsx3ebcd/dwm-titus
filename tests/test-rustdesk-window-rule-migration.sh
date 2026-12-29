#!/bin/sh
# The old lowercase RustDesk rule is migrated once, with a backup; a current rule is left alone.
set -eu
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
cat >"$d/r.toml" <<'T'
rules = [
  { class="rustdesk", title=" - RustDesk", tags=9, isfloating=1, noswallow=1 },
]
T
python3 scripts/dwm-migrate-rustdesk-window-rule "$d/r.toml" >/dev/null
grep -q '{ class="Rustdesk", cmd="--cm", hidden=1, noswallow=1 },' "$d/r.toml"
! grep -q 'class="rustdesk"' "$d/r.toml"
ls "$d"/r.toml.before-rustdesk-* >/dev/null
cp "$d/r.toml" "$d/same"; python3 scripts/dwm-migrate-rustdesk-window-rule "$d/r.toml" >/dev/null
cmp "$d/r.toml" "$d/same"
echo "rustdesk window rule migration: ok"
