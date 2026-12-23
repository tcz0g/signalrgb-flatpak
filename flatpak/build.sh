#!/bin/bash
set -euo pipefail
APPID="dev.tcz0g.SignalRGB"

# unwrap the vendor deb (name varies with version, sha256-pinned in the manifest)
ar x "$(ls signalrgb_*.deb | head -n1)"
tar -xf "$(ls data.tar.* | head -n1)"

mkdir -p /app/opt
cp -a opt/signalrgb /app/opt/

mkdir -p /app/bin
cat > /app/bin/signalrgb <<'SHIM'
#!/bin/sh
# make the host's udev rules dir visible (flatpak reserves /etc; host-etc rides at /run/host/etc)
[ -r /run/host/etc/udev ] && ln -sfn /run/host/etc/udev /etc/udev 2>/dev/null
export LD_LIBRARY_PATH="/app/opt/signalrgb/lib:/app/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export QT_PLUGIN_PATH="/app/opt/signalrgb/plugins"
export QML_IMPORT_PATH="/app/opt/signalrgb/qml"
export QML2_IMPORT_PATH="/app/opt/signalrgb/qml"
export QTWEBENGINEPROCESS_PATH="/app/opt/signalrgb/QtWebEngineProcess"
export QTWEBENGINE_RESOURCES_PATH="/app/opt/signalrgb/resources"
export QTWEBENGINE_LOCALES_PATH="/app/opt/signalrgb/translations/qtwebengine_locales"
export TESSDATA_PREFIX="/app/share/tessdata"
exec /app/opt/signalrgb/SignalRgb "$@"
SHIM
chmod +x /app/bin/signalrgb

mkdir -p /app/share/applications /app/share/icons
sed -e "s/^Exec=.*/Exec=signalrgb/" -e "s/^Icon=.*/Icon=${APPID}/" \
  usr/share/applications/signalrgb.desktop > /app/share/applications/${APPID}.desktop

if [ -d usr/share/icons/hicolor ]; then
  cp -a usr/share/icons/hicolor /app/share/icons/
  for apps in /app/share/icons/hicolor/*/apps; do
    px=$(basename "$(dirname "$apps")")
    case "$px" in 1024x1024) continue;; esac
    if [ -f "$apps/signalrgb.png" ]; then cp "$apps/signalrgb.png" "$apps/${APPID}.png"; fi
  done
fi

# ship the vendor udev rules inside the bundle so a setup script can install them on the host
mkdir -p /app/share/signalrgb
cp etc/udev/rules.d/72-signalrgb.rules /app/share/signalrgb/
