#!/usr/bin/env bash
# Wallpaper picker: SUPER+W opens a keyboard-driven fuzzel/wofi/rofi list
# of images in your wallpaper directory, applies the pick with swww
# (falls back to hyprpaper), and remembers it across restarts.
#
# Usage:
#   wallpaper-select.sh            interactive picker
#   wallpaper-select.sh --restore  silently re-apply last saved wallpaper
#
# Requires ONE of: swww, hyprpaper (auto-detected).
# Requires ONE of: fuzzel, wofi, rofi (auto-detected).

set -euo pipefail

CACHE_DIR="$HOME/.cache/hypr"
STATE_FILE="$CACHE_DIR/current_wallpaper"
mkdir -p "$CACHE_DIR"

# Auto-detect wallpaper directory: prefer an existing one, else default.
for d in "$HOME/Pictures/Wallpapers" "$HOME/.config/wallpapers" "$HOME/wallpapers"; do
    if [ -d "$d" ]; then WALL_DIR="$d"; break; fi
done
WALL_DIR="${WALL_DIR:-$HOME/Pictures/Wallpapers}"
mkdir -p "$WALL_DIR"

apply_wallpaper() {
    local path="$1"
    [ -f "$path" ] || return 1
    if command -v swww >/dev/null 2>&1; then
        swww query >/dev/null 2>&1 || swww init
        swww img "$path" --transition-type fade --transition-duration 0.4
    elif command -v hyprpaper >/dev/null 2>&1; then
        # hyprpaper needs the path preloaded before it can be set as wallpaper.
        hyprctl hyprpaper preload "$path" >/dev/null 2>&1 || true
        hyprctl hyprpaper wallpaper ",${path}" >/dev/null 2>&1 || true
    elif command -v swaybg >/dev/null 2>&1; then
        # No smooth transition, but works today with zero extra install —
        # a fine stopgap until swww builds cleanly. `dnf install swaybg`.
        pkill -x swaybg 2>/dev/null || true
        (swaybg -i "$path" -m fill &)
    else
        notify-send "Wallpaper" "No wallpaper backend found (install swww, hyprpaper, or swaybg)" 2>/dev/null || true
        exit 1
    fi
    echo "$path" > "$STATE_FILE"
}

if [ "${1:-}" = "--restore" ]; then
    [ -f "$STATE_FILE" ] && apply_wallpaper "$(cat "$STATE_FILE")"
    exit 0
fi

# Build the picker list (filenames only, newline separated).
mapfile -t files < <(find "$WALL_DIR" -maxdepth 1 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
    -printf '%f\n' | sort)

if [ "${#files[@]}" -eq 0 ]; then
    notify-send "Wallpaper" "No images found in $WALL_DIR" 2>/dev/null || true
    exit 1
fi

pick_with() {
    if command -v fuzzel >/dev/null 2>&1; then
        printf '%s\n' "${files[@]}" | fuzzel --dmenu --prompt "Wallpaper: "
    elif command -v wofi >/dev/null 2>&1; then
        printf '%s\n' "${files[@]}" | wofi --dmenu --prompt "Wallpaper: "
    elif command -v rofi >/dev/null 2>&1; then
        printf '%s\n' "${files[@]}" | rofi -dmenu -p "Wallpaper"
    else
        notify-send "Wallpaper" "No launcher found (install fuzzel, wofi, or rofi)" 2>/dev/null || true
        exit 1
    fi
}

choice="$(pick_with || true)"
[ -z "${choice:-}" ] && exit 0   # user cancelled

apply_wallpaper "$WALL_DIR/$choice"
