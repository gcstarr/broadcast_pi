#!/usr/bin/env bash
# Starts the broadcast control web page and the YouTube broadcast together, without needing npm.
# Usage: ./start.sh
# Optional overrides: BROADCAST_CONFIG (default kays.json), WEB_PORT (default 8000),
#   CAMERA_IP (default: read from the config), PYTHON (default ~/broadcast_venv/bin/python3)
set -euo pipefail

cd "$(dirname "$0")"
export BROADCAST_CONFIG="${BROADCAST_CONFIG:-kays.json}"
WEB_PORT="${WEB_PORT:-8000}"
PYTHON="${PYTHON:-$HOME/broadcast_venv/bin/python3}"

./web_control.sh "${CAMERA_IP:-}" "$WEB_PORT" &
WEB_PID=$!
trap 'kill $WEB_PID 2>/dev/null' EXIT

"$PYTHON" broadcast.py -c "$BROADCAST_CONFIG"
