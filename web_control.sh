#!/usr/bin/env bash
# Starts the broadcast control web page (html/) and forwards the page's PTZ requests on port 8080 to the camera.
# Usage: ./web_control.sh [camera-ip] [web_port]   then browse to http://localhost:<web_port>/
# If camera-ip is empty, it's read from source_rtsp_stream in $BROADCAST_CONFIG (default kays.json).
# Requires: sudo apt install php-cli socat
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HTML_DIR="$SCRIPT_DIR/html"
CAMERA_IP="${1:-}"
WEB_PORT="${2:-8000}"

if [ -z "$CAMERA_IP" ]; then
    CONFIG="${BROADCAST_CONFIG:-$SCRIPT_DIR/kays.json}"
    # source_rtsp_stream looks like <user>:<pass>@<camera-ip>/<path>
    CAMERA_IP="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("source_rtsp_stream","").split("@")[-1].split("/")[0].split(":")[0])' "$CONFIG")"
    [ -n "$CAMERA_IP" ] || { echo "No camera IP given and none found in $CONFIG. Usage: $0 [camera-ip] [web_port]" >&2; exit 1; }
fi

for cmd in php socat; do
    command -v "$cmd" >/dev/null || { echo "$cmd is not installed, run: sudo apt install php-cli socat" >&2; exit 1; }
done

# control.php exits with an error if these files don't exist yet
mkdir -p "$HTML_DIR/status"
touch "$HTML_DIR/status/status" "$HTML_DIR/status/watching"

# control.js sends PTZ commands to port 8080 on the web host, pass those through to the camera's HTTP API
socat TCP-LISTEN:8080,fork,reuseaddr "TCP:$CAMERA_IP:80" &
SOCAT_PID=$!

echo "Broadcast control page: http://localhost:$WEB_PORT/  (Ctrl+C to stop)"
cd "$HTML_DIR"
php -S "0.0.0.0:$WEB_PORT" -t "$HTML_DIR" &
PHP_PID=$!

# Stop both servers when this script exits, including when another script kills it with SIGTERM
trap 'kill $SOCAT_PID $PHP_PID 2>/dev/null' EXIT
trap 'exit 143' TERM INT
wait $PHP_PID
