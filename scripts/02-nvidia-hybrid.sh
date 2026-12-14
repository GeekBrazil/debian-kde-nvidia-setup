#!/usr/bin/env bash
set -euo pipefail

sudo sed -i 's/main non-free-firmware/main contrib non-free non-free-firmware/g' /etc/apt/sources.list
sudo apt update && sudo apt install -y \
  linux-headers-amd64 nvidia-driver firmware-misc-nonfree

echo "==> Concluído. Reinicie o notebook e valide com: nvidia-smi"
