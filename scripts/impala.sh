#!/usr/bin/env bash
# Compatibility wrapper: launches the graphical Wi-Fi/Bluetooth panels.
# Usage:
#   impala              -> Wi-Fi/Bluetooth chooser
#   impala wifi         -> Wi-Fi panel
#   impala bt|bluetooth -> Bluetooth panel
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-}" in
  wifi) exec python3 "$SCRIPT_DIR/wifi-panel.py" ;;
  bt|bluetooth) exec python3 "$SCRIPT_DIR/bluetooth-panel.py" ;;
  *) exec python3 "$SCRIPT_DIR/impala-menu.py" ;;
esac
