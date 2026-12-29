#!/usr/bin/env bash
# Wallpaper picker (preserved bind target: SUPER+W -> this script)
# Uses rofi when available, falls back to fuzzel/wofi. Uses swww when its daemon is available, otherwise swaybg/hyprpaper.
set -euo pipefail
shopt -s nullglob

WALLDIR="${WALLDIR:-$HOME/Pictures/Wallpapers}"
THUMBDIR="${THUMBDIR:-$HOME/.cache/wallpaper_thumbs}"
STATE_FILE="$HOME/.cache/hypr/current_wallpaper"
GENERATOR_SCRIPT="$HOME/.config/hypr/gen-thumbs.sh"
ROFI_THEME="$HOME/.config/rofi/wallpaper-grid.rasi"
MATUGEN_MODE="scheme-dark"
SWWW_OPTS=(--transition-pos 0.8,0.1)
TRANSITIONS=(wipe grow outer center any fade wave)
SWWW_DAEMON=""

for candidate in swww-daemon awww-daemon; do
  if command -v "$candidate" >/dev/null 2>&1; then
    SWWW_DAEMON="$candidate"
    break
  fi
done

mkdir -p "$WALLDIR" "$THUMBDIR" "$(dirname "$STATE_FILE")"

ensure_swww_daemon() {
  [[ -n "$SWWW_DAEMON" ]] || return 1
  command -v swww >/dev/null 2>&1 || return 1
  swww query >/dev/null 2>&1 && return 0
  nohup "$SWWW_DAEMON" >/dev/null 2>&1 &
  for _ in {1..20}; do
    swww query >/dev/null 2>&1 && return 0
    sleep 0.1
  done
  return 1
}

apply_wallpaper() {
  local path="$1"
  [[ -f "$path" ]] || return 1

  if ensure_swww_daemon; then
    local transition="${TRANSITIONS[RANDOM % ${#TRANSITIONS[@]}]}"
    swww img "$path" --transition-type "$transition" "${SWWW_OPTS[@]}" >/dev/null 2>&1 && return 0
  fi

  if command -v swaybg >/dev/null 2>&1; then
    pkill -x swaybg 2>/dev/null || true
    nohup swaybg -i "$path" -m fill >/dev/null 2>&1 &
    return 0
  fi

  if command -v hyprpaper >/dev/null 2>&1; then
    hyprctl hyprpaper preload "$path" >/dev/null 2>&1 || true
    hyprctl hyprpaper wallpaper ",${path}" >/dev/null 2>&1 || true
    return 0
  fi

  return 1
}

if [[ "${1:-}" == "--restore" ]]; then
  [[ -f "$STATE_FILE" ]] || exit 0
  apply_wallpaper "$(cat "$STATE_FILE")" || true
  exit 0
fi

if [[ -n "$GENERATOR_SCRIPT" && -x "$GENERATOR_SCRIPT" ]]; then
  "$GENERATOR_SCRIPT" >/dev/null 2>&1 || true
fi

generate_rofi_list() {
  for wall in "$WALLDIR"/*.{jpg,jpeg,png,webp,gif}; do
    [[ -f "$wall" ]] || continue
    base="$(basename "$wall")"
    thumb="$THUMBDIR/$base.png"
    icon="$wall"
    [[ -f "$thumb" ]] && icon="$thumb"
    printf '%s\0icon\x1f%s\n' "$base" "$icon"
  done
}

pick() {
  if command -v rofi >/dev/null 2>&1; then
    generate_rofi_list | rofi -dmenu -i -show-icons -theme "$ROFI_THEME" -p "󰸉 " 2>/dev/null || true
  elif command -v fuzzel >/dev/null 2>&1; then
    find "$WALLDIR" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) -printf '%f\n' | sort | fuzzel --dmenu --prompt "Wallpaper: " || true
  elif command -v wofi >/dev/null 2>&1; then
    find "$WALLDIR" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) -printf '%f\n' | sort | wofi --dmenu --prompt "Wallpaper: " || true
  else
    return 1
  fi
}

selected_base="$(pick)"
[[ -n "${selected_base:-}" ]] || exit 0
selected_base="$(printf '%s' "$selected_base" | sed 's/[[:space:]]*$//')"
selected_wall="$WALLDIR/$selected_base"
[[ -f "$selected_wall" ]] || exit 0

apply_wallpaper "$selected_wall" || exit 1
printf '%s\n' "$selected_wall" > "$STATE_FILE"

if command -v matugen >/dev/null 2>&1; then
  matugen image "$selected_wall" -m "$MATUGEN_MODE" >/dev/null 2>&1 || matugen image "$selected_wall" >/dev/null 2>&1 || true
fi

pkill -USR2 waybar 2>/dev/null || true
exit 0
