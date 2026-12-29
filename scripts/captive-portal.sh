#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/hypr"
STATE_FILE="$STATE_DIR/captive-portal.state"
LOG_FILE="$STATE_DIR/captive-portal.log"
mkdir -p "$STATE_DIR"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >> "$LOG_FILE"; }

notify() {
  local title="$1" body="$2" urgency="${3:-normal}"
  if command -v notify-send >/dev/null 2>&1; then
    notify-send -a "Network" -u "$urgency" "$title" "$body" || true
  fi
}

portal_url() {
  local url=""
  if command -v nmcli >/dev/null 2>&1; then
    url="$(nmcli -t -f CONNECTIVITY-CHECK-URI general show 2>/dev/null | head -n1 | cut -d: -f2- || true)"
  fi
  [ -n "$url" ] || url="http://detectportal.firefox.com/canonical.html"
  printf '%s\n' "$url"
}

open_portal() {
  local url
  url="$(portal_url)"
  # Resolve redirect/captive destination when possible.
  local dest="$url"
  if command -v curl >/dev/null 2>&1; then
    local loc
    loc="$(curl -sS -o /dev/null -m 5 -w '%{redirect_url}' "$url" || true)"
    [ -n "$loc" ] && dest="$loc"
  fi
  log "opening portal: $dest"
  xdg-open "$dest" >/dev/null 2>&1 &
}

last_state() { [ -f "$STATE_FILE" ] && cat "$STATE_FILE" || echo "unknown"; }
set_state() { printf '%s\n' "$1" > "$STATE_FILE"; }

check_once() {
  command -v nmcli >/dev/null 2>&1 || exit 0
  local connectivity state ssid prev
  connectivity="$(nmcli -t -f CONNECTIVITY general 2>/dev/null | head -n1 | cut -d: -f2- || echo unknown)"
  state="$(nmcli -t -f STATE general 2>/dev/null | head -n1 | cut -d: -f2- || echo unknown)"
  ssid="$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | awk -F: '$1=="yes"{print substr($0,5); exit}' || true)"
  prev="$(last_state)"
  log "check connectivity=$connectivity state=$state ssid=${ssid:-<none>} prev=$prev"

  case "$connectivity" in
    portal|limited)
      if [ "$prev" != "portal:${ssid}" ]; then
        notify "Sign-in required" "${ssid:-This network} needs browser sign-in. Opening login page..." normal
        open_portal
        set_state "portal:${ssid}"
      fi
      ;;
    full)
      if [[ "$prev" == portal:* ]]; then
        notify "Connected" "${ssid:-Network} is online." low
      fi
      set_state "full:${ssid}"
      ;;
    none)
      set_state "none:${ssid}"
      ;;
    *)
      set_state "${connectivity}:${ssid}"
      ;;
  esac
}

watch_mode() {
  check_once
  # React to connectivity/state changes; nmcli monitor is event-driven.
  nmcli monitor 2>/dev/null | while IFS= read -r line; do
    case "$line" in
      *Connectivity*|*connectivity*|*State*|*connected*|*disconnected*|*portal*|*limited*|*full*)
        sleep 1
        check_once
        ;;
    esac
  done
}

case "${1:-}" in
  --once) check_once ;;
  --open) open_portal ;;
  --watch|"") watch_mode ;;
  *) echo "usage: $0 [--watch|--once|--open]" >&2; exit 2 ;;
esac
