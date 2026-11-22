#!/usr/bin/env bash
# Starts the broadcast control web page (html/) and forwards the page's PTZ requests on port 8080 to the camera.
# Usage: ./web_control.sh <camera-ip> [web_port]   then browse to http://localhost:<web_port>/
# Requires: sudo apt install php-cli socat
set -euo pipefail

CAMERA_IP="${1:?Usage: $0 <camera-ip> [web_port]}"
WEB_PORT="${2:-8000}"
HTML_DIR="$(cd "$(dirname "$0")/html" && pwd)"

for cmd in php socat; do
    command -v "$cmd" >/dev/null || { echo "$cmd is not installed, run: sudo apt install php-cli socat" >&2; exit 1; }
done

# control.php exits with an error if these files don't exist yet
mkdir -p "$HTML_DIR/status"
touch "$HTML_DIR/status/status" "$HTML_DIR/status/watching"

# control.js sends PTZ commands to port 8080 on the web host, pass those through to the camera's HTTP API
socat TCP-LISTEN:8080,fork,reuseaddr "TCP:$CAMERA_IP:80" &
SOCAT_PID=$!
trap 'kill $SOCAT_PID 2>/dev/null' EXIT

echo "Broadcast control page: http://localhost:$WEB_PORT/  (Ctrl+C to stop)"
cd "$HTML_DIR"
php -S "0.0.0.0:$WEB_PORT" -t "$HTML_DIR"
