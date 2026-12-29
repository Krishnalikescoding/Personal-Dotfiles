#!/usr/bin/env bash
# Distraction-free toggle. SUPER+SHIFT+F / CTRL+SHIFT+F.
# Hides Waybar and mutes non-critical notifications (mako "quiet" mode).
# Press again to restore.
set -euo pipefail

STATE_FILE="/tmp/hypr-focus-mode"

if [ -f "$STATE_FILE" ]; then
    # ---- restore ----
    rm -f "$STATE_FILE"
    if pgrep -x waybar >/dev/null 2>&1; then
        pkill -USR1 -x waybar 2>/dev/null || true
    else
        (waybar >/dev/null 2>&1 & disown)
    fi
    command -v makoctl >/dev/null 2>&1 && makoctl set-mode default 2>/dev/null || true
    notify-send "Focus mode" "Off" 2>/dev/null || true
else
    # ---- enable ----
    touch "$STATE_FILE"
    if pgrep -x waybar >/dev/null 2>&1; then
        pkill -USR1 -x waybar 2>/dev/null || true
    else
        (waybar >/dev/null 2>&1 & disown)
        sleep 0.3
        pkill -USR1 -x waybar 2>/dev/null || true
    fi
    command -v makoctl >/dev/null 2>&1 && makoctl set-mode do-not-disturb 2>/dev/null || true
    notify-send "Focus mode" "On" 2>/dev/null || true
fi
