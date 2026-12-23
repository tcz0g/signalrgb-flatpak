# SignalRGB Flatpak

## If you have an Arch- or Debian based Distro, please refer to the official [install](https://signalrgb.com/linux/#installation) guide

Flatpak packaging for [SignalRGB](https://signalrgb.com) Linux (x86_64),
tested on Bazzite 45 & CachyOS but works on any distro with Flatpak.

Built from the vendor's own `.deb` payload (fetched from `pkgs.signalrgb.com`
at build time, SHA256-pinned, shipped unmodified) plus Ubuntu 24.04 runtime
libs the Freedesktop base runtime lacks (tesseract, krb5 - also
SHA256-pinned from `archive.ubuntu.com`). The app bundles its own private
Qt6/WebEngine stack inside the payload, so no Qt is needed from the system.

## Build

No root needed:

```bash
./update-manifest.sh       # optional: bump pin to upstream latest (rewrites url+sha in manifest)
flatpak install -y --user flathub org.flatpak.Builder
flatpak run org.flatpak.Builder --force-clean --sandbox --user \
  --repo=./flatpak/repo ./flatpak/build ./flatpak/dev.tcz0g.SignalRGB.json
flatpak build-bundle flatpak/repo SignalRGB.flatpak dev.tcz0g.SignalRGB
```

Builds are pinned (url + sha256 in the manifest) so they're reproducible and
a silently-changed upstream can't flow in unnoticed. `./update-manifest.sh`
bumps the pin against SignalRGB's apt index - review the one-line manifest
diff before building. The build itself never queries "latest".

## Install

```bash
flatpak install -y ./SignalRGB.flatpak   # or double-click in a file manager
bash setup-signalrgb.sh                  # one-time udev setup (needs sudo)
# log out and back in
```

The udev rules must live on the host - no sandboxed app can install them
itself. `setup-signalrgb.sh` extracts the vendor rule file from the installed
flatpak, writes it to `/etc/udev/rules.d/`, creates the `plugdev`/`i2c`
groups and adds your user.

## Uninstall

```bash
flatpak uninstall dev.tcz0g.SignalRGB
rm -rf ~/.var/app/dev.tcz0g.SignalRGB          # optional: app data/config
# optional: the udev rules are a host file, not part of the flatpak:
# sudo rm /etc/udev/rules.d/72-signalrgb.rules && sudo udevadm control --reload-rules
```

## Known limitations

- **Multiple instances:** the sandbox isolates `/tmp` and `/dev/shm`, and
  SignalRGB's single-instance lock (Qt shared memory "VortxEngine" plus its
  owner-PID check) cannot survive different PID namespaces. Sharing host
  `/tmp` was tested: the lock sees foreign PIDs, deems itself stale, and
  **both** instances crash - do not do it. This is not fixable from
  packaging; use `launch-signalrgb.sh` in this repo as your launcher (it
  refuses to start a second copy) or just lean on the tray. Strays:
  `flatpak ps` / `flatpak kill dev.tcz0g.SignalRGB`.
- **"Minimize to tray" / "Start minimized" toggles do nothing and do not
  persist** - never written to `SignalRgb.conf` on Linux (verified identically
  on the native package and this flatpak, fresh configs), and the tray icon is
  created at startup regardless. Upstream Linux-beta gap, not sandbox-related.
- **"Start on system start" toggle is a no-op under Flatpak** - the app writes
  its autostart entry into the sandboxed config, which no host session manager
  reads. Autostart host-side instead: `flatpak run dev.tcz0g.SignalRGB`
  (or `launch-signalrgb.sh`) via your compositor's/KDE's autostart.
- **GPU-heavy sessions can crash the app** - when VRAM runs dry while gaming,
  WebEngine's GPU compositor dies on a failed allocation
  ("NativeSkiaOutputDevice: Leaking graphics resources" -> SIGSEGV in
  VizCompositorThread). Opt-in mitigation if you hit it:
  `flatpak override --user dev.tcz0g.SignalRGB --env=QTWEBENGINE_CHROMIUM_FLAGS=--disable-gpu`
  (deliberately not the default - fine on GPUs with VRAM headroom).
- **Tray requires a StatusNotifier host** (KDE/plasma, waybar, eww, Hyprland
  shells with a tray like Noctalia). Pure Sway with no tray widget cannot show
  it either way.
- **Dashboard yellow icons are expected on Linux** and are *not* sandbox or
  permission problems:
  - `Failure to find/grab NvApi ... GPU control disabled` - NVAPI is a
    Windows API; SignalRGB's Linux GPU-RGB path is incomplete upstream.
    NVML itself resolves fine inside the sandbox, verified.
  - `Failure to open SMBUS driver` + yellow `Internals Driver` - SignalRGB
    needs its own out-of-tree **kernel driver** (dkms) for RAM/MB SMBus
    control; it is host-side and out of reach for any sandboxed install.
    USB devices are unaffected.
  - `Admin Status` yellow - informational (the app is not running as root).
- **Game/app autodetection does not work** (flatpak masks other processes in
  `/proc`; there is no `--share=pid` escape hatch). Device control, effects,
  profiles all work. For full features on Bazzite (or other Fedora based distros) use a layered RPM install
  instead (e.g. [signalrgb-rpm](https://github.com/TheRealHyperno/signalrgb-rpm)).
- The in-app "Setup Required / pkexec" flow cannot work in a sandbox, the app
  detects already-installed rules instead (via `host-etc`), so run the setup
  script if it ever appears.

## Updating to a new SignalRGB version

1. `./update-manifest.sh` - rewrites the pinned url/sha256/filename in
   `flatpak/dev.tcz0g.SignalRGB.json` from the vendor apt index.
2. If the payload's `opt/signalrgb/lib` content changed, diff the NEEDED
   sonames against the runtime and adjust the `ubuntu-deps` module.

The Ubuntu dependency pins in `ubuntu-deps` never change (noble is frozen);
only the vendor pin moves.

## ToS note

SignalRGB has **not** authorized public redistribution of the Linux beta
binaries - their known repackager stopped publishing COPR artifacts over
exactly this. That is why this repo ships **only build metadata** (URLs +
SHA256 pins), never payload binaries. Run the build yourself.

## License

Packaging metadata: MIT. The SignalRGB payload itself is proprietary,
governed by the [SignalRGB EULA](https://signalrgb.com/eula/); it is fetched
from the vendor unmodified and is not part of this repository.
