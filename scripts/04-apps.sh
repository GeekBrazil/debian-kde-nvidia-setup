#!/usr/bin/env bash
set -euo pipefail

sudo apt update && sudo apt install -y \
  rclone gh adb obs-studio blender vlc kdenlive

curl -fsSL -o /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
OBSIDIAN_URL=$(curl -s https://api.github.com/repos/obsidianmd/obsidian-releases/releases/latest | jq -r '.assets[] | select(.name | endswith("_amd64.deb")) | .browser_download_url')
curl -fsSL -o /tmp/obsidian.deb "$OBSIDIAN_URL"

sudo apt install -y /tmp/google-chrome.deb /tmp/obsidian.deb
rm -f /tmp/google-chrome.deb /tmp/obsidian.deb

curl -fsS https://dl.brave.com/install.sh | sh
