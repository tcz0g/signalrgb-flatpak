#!/bin/bash
# One-time host setup for SignalRGB device access.
# Run AFTER installing the flatpak, BEFORE first device use.
set -euo pipefail

command -v flatpak >/dev/null || { echo "flatpak not found"; exit 1; }
flatpak info dev.tcz0g.SignalRGB >/dev/null 2>&1 || { echo "Install the SignalRGB flatpak first"; exit 1; }

flatpak run --command=sh dev.tcz0g.SignalRGB -c "cat /app/share/signalrgb/72-signalrgb.rules" \
  | sudo tee /etc/udev/rules.d/72-signalrgb.rules >/dev/null

getent group plugdev >/dev/null || sudo groupadd -r plugdev
getent group i2c    >/dev/null || sudo groupadd -r i2c
sudo usermod -aG plugdev,i2c "$USER" 2>/dev/null || true

sudo udevadm control --reload-rules
sudo udevadm trigger

echo "udev rules installed. Log out and back in, then start SignalRGB."
