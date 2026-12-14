#!/usr/bin/env bash
set -euo pipefail

sudo apt update && sudo apt install -y \
  git curl zstd jq ffmpeg python3 python3-pip \
  docker.io docker-compose systemd-zram-generator

sudo usermod -aG docker "$USER"

printf "[zram0]\nzram-size = ram / 2\ncompression-algorithm = zstd\nswap-priority = 100\n" | sudo tee /etc/systemd/zram-generator.conf >/dev/null

sudo systemctl daemon-reload && sudo systemctl start systemd-zram-setup@zram0.service
sudo swapon --show
