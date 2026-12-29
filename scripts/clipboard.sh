#!/usr/bin/env bash
# Clipboard history picker. SUPER+V.
# Backend: cliphist (fed by `wl-paste --watch cliphist store`, started
# at Hyprland launch — see autostart block in hyprland.lua).
set -euo pipefail

if ! command -v cliphist >/dev/null 2>&1; then
    notify-send "Clipboard" "cliphist not installed" 2>/dev/null || true
    exit 1
fi

picker() {
    if command -v fuzzel >/dev/null 2>&1; then
        fuzzel --dmenu --prompt "Clipboard: "
    elif command -v wofi >/dev/null 2>&1; then
        wofi --dmenu --prompt "Clipboard: "
    elif command -v rofi >/dev/null 2>&1; then
        rofi -dmenu -p "Clipboard"
    fi
}

selection="$(cliphist list | picker || true)"
[ -z "${selection:-}" ] && exit 0

cliphist decode <<< "$selection" | wl-copy
