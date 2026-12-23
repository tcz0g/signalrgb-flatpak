#!/bin/bash
# Singleton launcher for the SignalRGB flatpak.
# The app's own single-instance lock (Qt shared memory "VortxEngine") cannot
# work across flatpak sandboxes, so gate launches here instead.
APP=dev.tcz0g.SignalRGB
if flatpak ps --columns=application 2>/dev/null | grep -qx "$APP"; then
  echo "SignalRGB is already running (see: flatpak ps). Not starting a second copy."
  exit 0
fi
exec flatpak run "$APP" "$@"
