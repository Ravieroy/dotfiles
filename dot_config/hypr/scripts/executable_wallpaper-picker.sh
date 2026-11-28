#!/usr/bin/env bash

WALLPAPER_DIR="$HOME/.config/hypr/wallpapers"
ROFI_THEME="$HOME/.config/rofi/wallpaper.rasi"

# Start awww daemon if necessary
if ! pgrep -x awww-daemon >/dev/null; then
    awww-daemon >/dev/null 2>&1 &
    sleep 0.5
fi

# Load wallpapers
mapfile -d '' -t WALLPAPERS < <(
    find "$WALLPAPER_DIR" -type f \
        \( \
            -iname '*.jpg' \
            -o -iname '*.jpeg' \
            -o -iname '*.png' \
            -o -iname '*.webp' \
        \) \
        -print0 | sort -z
)

# Nothing found
if (( ${#WALLPAPERS[@]} == 0 )); then
    rofi \
        -e "No wallpapers found in $WALLPAPER_DIR" \
        -theme "$ROFI_THEME"
    exit 1
fi

# Open wallpaper gallery
SELECTED=$(
    for wallpaper in "${WALLPAPERS[@]}"; do
        printf '%s\0icon\x1f%s\n' \
            "$(basename "$wallpaper")" \
            "$wallpaper"
    done |
    rofi \
        -dmenu \
        -show-icons \
        -no-custom \
        -format i \
        -p "Wallpaper" \
        -theme "$ROFI_THEME"
)

# Escape pressed
[[ -z "$SELECTED" ]] && exit 0

WALLPAPER="${WALLPAPERS[$SELECTED]}"

# Set selected wallpaper
awww img "$WALLPAPER" \
    --transition-type fade \
    --transition-duration 1
