#!/usr/bin/env bash
# Compact keyboard-navigable power menu. SUPER+ESC.
set -euo pipefail

options="Lock\nLogout\nSuspend\nReboot\nShutdown"

pick() {
    if command -v fuzzel >/dev/null 2>&1; then
        echo -e "$options" | fuzzel --dmenu --prompt "Power: "
    elif command -v wofi >/dev/null 2>&1; then
        echo -e "$options" | wofi --dmenu --prompt "Power: "
    elif command -v rofi >/dev/null 2>&1; then
        echo -e "$options" | rofi -dmenu -p "Power"
    fi
}

choice="$(pick || true)"

case "$choice" in
    Lock)     hyprlock ;;
    Logout)   hyprctl dispatch exit ;;
    Suspend)  systemctl suspend ;;
    Reboot)   systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
    *)        exit 0 ;;
esac
