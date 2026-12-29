#!/usr/bin/env bash
set -euo pipefail

direction="${1:-}"
if [ "$direction" != "up" ] && [ "$direction" != "down" ]; then
    exit 1
fi

if [ -d /sys/class/backlight/acpi_video0 ]; then
    opts=(-d acpi_video0 -n2)
    delta="10%"
elif [ -d /sys/class/backlight/intel_backlight ]; then
    opts=(-d intel_backlight -e4 -n2)
    delta="5%"
else
    opts=()
    delta="5%"
fi

if [ "$direction" = "up" ]; then
    brightnessctl "${opts[@]}" set "${delta}+" -q
else
    brightnessctl "${opts[@]}" set "${delta}-" -q
fi

pct=$(brightnessctl "${opts[@]}" -m | cut -d, -f4)
notify-send -r 9912 -t 1500 "Brightness: $pct"
