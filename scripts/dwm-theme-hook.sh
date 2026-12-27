#!/bin/bash
# dwm-theme-hook.sh — Post-theme-change hook.
# Called by dwm-quickshell-controlcenter after theme-set completes.
# Updates mybash/starship palette to match the active dwm theme.

set -euo pipefail

THEME_NAME=${1:-}
[[ -n $THEME_NAME ]] || exit 0

# Map dwm theme -> starship palette
declare -A THEME_MAP=(
    [nord]=nord
    [dracula]=dracula
    [gruvbox]=rangrez
    [catppuccin]=claude
    [tokyonight]=haveli
    [onedark]=kagaz
    [solarized]=peacock
    [rosepine]=jharokha
    [everforest]=peacock
    [monochrome]=kagaz
    [catppuccin-latte]=kagaz
    [gruvbox-light]=rangrez
    [solarized-light]=peacock
    [rosepine-dawn]=jharokha
    [tokyonight-day]=haveli
)

STARSHIP_PALETTE=${THEME_MAP[$THEME_NAME]:-nord}

# Apply starship palette if the script exists
STARSHIP_THEME=""
for candidate in \
    "$HOME/.local/bin/starship-theme" \
    "$HOME/mybash/starship-theme" \
    "$(dirname "${BASH_SOURCE[0]}")/../../mybash/starship-theme"; do
    if [[ -x $candidate ]]; then
        STARSHIP_THEME=$candidate
        break
    fi
done

if [[ -n $STARSHIP_THEME ]]; then
    "$STARSHIP_THEME" "$STARSHIP_PALETTE" 2>/dev/null || true
fi
