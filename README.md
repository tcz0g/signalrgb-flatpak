# SignalRGB Flatpak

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
flatpak install -y --user flathub org.flatpak.Builder
flatpak run org.flatpak.Builder --force-clean --sandbox --user \
  --repo=./flatpak/repo ./flatpak/build ./flatpak/dev.tcz0g.SignalRGB.json
flatpak build-bundle flatpak/repo SignalRGB.flatpak dev.tcz0g.SignalRGB
```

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

## Known limitations

- **Game/app autodetection does not work** (flatpak masks other processes in
  `/proc`; there is no `--share=pid` escape hatch). Device control, effects,
  profiles all work. For full features on Bazzite (or other Fedora based distros) use a layered RPM install
  instead (e.g. [signalrgb-rpm](https://github.com/TheRealHyperno/signalrgb-rpm)).
- The in-app "Setup Required / pkexec" flow cannot work in a sandbox, the app
  detects already-installed rules instead (via `host-etc`), so run the setup
  script if it ever appears.

## Updating to a new SignalRGB version

1. Get the new `.deb` URL + sha256 from the vendor apt index
   (`https://pkgs.signalrgb.com/apt/dists/.../Packages`).
2. Update `version`-pinned filename, URL and `sha256` of the signalrgb source
   in `flatpak/dev.tcz0g.SignalRGB.json`.
3. If the payload's `opt/signalrgb/lib` content changed, diff the NEEDED
   sonames against the runtime and adjust the `ubuntu-deps` module.

## ToS note

SignalRGB has **not** authorized public redistribution of the Linux beta
binaries - their known repackager stopped publishing COPR artifacts over
exactly this. That is why this repo ships **only build metadata** (URLs +
SHA256 pins), never payload binaries. Run the build yourself.

## License

Packaging metadata: MIT. The SignalRGB payload itself is proprietary,
governed by the [SignalRGB EULA](https://signalrgb.com/eula/); it is fetched
from the vendor unmodified and is not part of this repository.
