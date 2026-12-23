#!/bin/bash
# Ubuntu debs needed by the app: krb5 (gssapi), tesseract (+leptonica, keyutils), eng OCR data.
# Unpack into /app/lib + /app/share/tessdata. Flatpak's runtime lacks tesseract/gssapi.
set -euo pipefail

rm -rf u && mkdir u
for deb in ./*.deb; do
  d=$(basename "$deb" .deb)
  debabs=$(realpath "$deb")
  mkdir "u/$d"
  ( cd "u/$d" && ar x "$debabs" && tar -xf data.tar.* )
done
cd u

mkdir -p /app/lib /app/share/tessdata
for d in */; do
  l="$d/usr/lib/x86_64-linux-gnu"
  [ -d "$l" ] && cp -an "$l/." /app/lib/ || true
done

td=$(find . -type d -name tessdata | head -1)
cp -a "$td/." /app/share/tessdata/

# Fallbacks only: the Ubuntu libbz2-1.0/libjpeg-turbo8 debs above normally
# provide these sonames. If they're ever removed, ln -sf kicks in - NOTE the
# libjpeg fallback is incomplete (Fedora's .so.62 lacks the LIBJPEG_8.0
# symbol version liblept demands) and will fail at runtime, not link time.
ld=/usr/lib/x86_64-linux-gnu
[ -e /app/lib/libbz2.so.1.0 ] || ln -sf $ld/libbz2.so.1 /app/lib/libbz2.so.1.0
[ -e /app/lib/libjpeg.so.8 ] || ln -sf $ld/libjpeg.so.62 /app/lib/libjpeg.so.8

ls /app/lib
