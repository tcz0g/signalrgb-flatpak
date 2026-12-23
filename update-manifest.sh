#!/bin/bash
# Bump the pinned vendor .deb (url/sha256/filename) in the flatpak manifest to
# the latest version in SignalRGB's apt repo. Keeps builds reproducible while
# tracking upstream: review the manifest diff, then rebuild.
set -euo pipefail
cd "$(dirname "$0")"
MAN="flatpak/dev.tcz0g.SignalRGB.json"

idx=$(mktemp); trap 'rm -f "$idx"' EXIT
curl -fsSL https://pkgs.signalrgb.com/apt/dists/stable/main/binary-amd64/Packages -o "$idx"

latest_version=$(awk '/^Version:/{print $2; exit}' "$idx")
file=$(awk '/^Filename:/{print $2; exit}' "$idx")
sha=$(awk '/^SHA256:/{print $2; exit}' "$idx")
url="https://pkgs.signalrgb.com/apt/$file"
filename=$(basename "$file")
[ -n "$latest_version" ] && [ -n "$sha" ] && [ -n "$file" ] || { echo "vendor index looks wrong"; exit 2; }

pinned=$(python3 - "$MAN" <<'EOF'
import json,sys
m=json.load(open(sys.argv[1]))
for mod in m["modules"]:
    for s in mod["sources"]:
        if "url" in s and "signalrgb" in s["url"] and s["url"].endswith(".deb"):
            print(s["filename"]); sys.exit()
EOF
)
echo "pinned = $pinned"
echo "latest = $filename (sha256 $sha)"
if [ "$pinned" = "$filename" ]; then echo "STATUS: up-to-date"; exit 0; fi

python3 - "$MAN" "$url" "$sha" "$filename" <<'EOF'
import json,sys
man,url,sha,filename=sys.argv[1:5]
m=json.load(open(man))
for mod in m["modules"]:
    for s in mod["sources"]:
        if "url" in s and "signalrgb" in s["url"] and s["url"].endswith(".deb"):
            s["url"],s["sha256"],s["filename"]=url,sha,filename
json.dump(m,open(man,"w"),indent=4)
EOF
echo "STATUS: manifest bumped to $filename - review the diff, then rebuild"
