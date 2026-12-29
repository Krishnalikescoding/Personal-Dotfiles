#!/usr/bin/env bash
# Screenshot helper: full / area / window.
# Uses grimblast if installed (nicer: clipboard + notify built in),
# else falls back to grim + slurp directly.
set -euo pipefail

MODE="${1:-full}"
OUT_DIR="$HOME/Pictures/Screenshots"
mkdir -p "$OUT_DIR"
FILE="$OUT_DIR/screenshot-$(date +%Y%m%d-%H%M%S).png"

if command -v grimblast >/dev/null 2>&1; then
    case "$MODE" in
        full)   grimblast copysave screen "$FILE" ;;
        area)   grimblast copysave area "$FILE" ;;
        window) grimblast copysave active "$FILE" ;;
    esac
    exit 0
fi

if ! command -v grim >/dev/null 2>&1; then
    notify-send "Screenshot" "grim not installed" 2>/dev/null || true
    exit 1
fi

case "$MODE" in
    full)
        grim "$FILE"
        ;;
    area)
        command -v slurp >/dev/null 2>&1 || { notify-send "Screenshot" "slurp not installed"; exit 1; }
        grim -g "$(slurp)" "$FILE"
        ;;
    window)
        geom=$(hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
        grim -g "$geom" "$FILE"
        ;;
esac

command -v wl-copy >/dev/null 2>&1 && wl-copy < "$FILE"
notify-send "Screenshot" "Saved to $FILE" 2>/dev/null || true
