#!/usr/bin/env bash
# Builds x264 and ffmpeg for broadcast_pi on Ubuntu running under WSL2 (x86_64).
# Usage: ./wsl_setup.sh [build_dir]   (build_dir defaults to ~/ffmpeg_build)
set -euo pipefail

if ! grep -qi microsoft /proc/version; then
    echo "This script is for Ubuntu running under WSL2, see README.md for Raspberry Pi instructions." >&2
    exit 1
fi

BUILD_DIR="${1:-$HOME/ffmpeg_build}"
# keep parallel compile jobs low, running out of memory can crash the whole WSL VM (override with JOBS=n)
JOBS="${JOBS:-4}"
mkdir -p "$BUILD_DIR"

sudo apt update
sudo apt install -y build-essential git nasm pkg-config libasound2-dev libmp3lame-dev libfontconfig1-dev libfreetype-dev libharfbuzz-dev

cd "$BUILD_DIR"
[ -d x264 ] || git clone --depth 1 https://code.videolan.org/videolan/x264.git
cd x264
./configure --enable-static --enable-pic
make -j"$JOBS"
sudo make install

cd "$BUILD_DIR"
[ -d ffmpeg ] || git clone --depth 1 https://git.ffmpeg.org/ffmpeg.git
cd ffmpeg
./configure --enable-gpl --enable-nonfree --enable-libx264 --enable-libmp3lame --enable-libfreetype --enable-libharfbuzz --enable-libfontconfig
make -j"$JOBS"
sudo make install
sudo ldconfig

echo
echo "ffmpeg installed: $(command -v ffmpeg)"
echo "Next, check that your RTSP camera is reachable and has both video and audio streams:"
echo '  ffprobe -hide_banner -rtsp_transport tcp -i "rtsp://<user>:<pass>@<camera-ip>/<path>"'
