#!/bin/bash
# Builds ROGUE DUELING for PCs (64-bit Windows) on Linux: a folder to unzip and play, without an installer. Run
# tools/build_android.py --sync-only first.
#   tools/godot/pc/build_app.sh OUTPUT_FOLDER
# OUTPUT_FOLDER gets ROGUE-DUELING/ with the program, its web/ files and engine/, the Node that runs the rules engine.
set -euo pipefail
version=4.7.2
source=https://github.com/godotengine/godot/releases/download/$version-stable/Godot_v$version-stable
templates=$HOME/.local/share/godot/export_templates/$version.stable
node_source=https://nodejs.org/dist/latest-v24.x
here=$(cd "$(dirname "$0")" && pwd)
out=$(mkdir -p "$1" && cd "$1" && pwd)
app=$out/ROGUE-DUELING
work=$(mktemp -d)

curl -sfL "${source}_linux.x86_64.zip" -o "$work/godot.zip" &
curl -sfL "$node_source/SHASUMS256.txt" -o "$work/sums.txt"
archive=$(grep -oE 'node-v[0-9.]+-win-x64\.zip' "$work/sums.txt")
curl -sfL "$node_source/$archive" -o "$work/$archive" &
if [ ! -f "$templates/windows_release_x86_64.exe" ]; then
  curl -sfL "${source}_export_templates.tpz" -o "$work/templates.zip"
  mkdir -p "$templates"
  unzip -qoj "$work/templates.zip" 'templates/windows_release_x86_64*' templates/version.txt -d "$templates"
fi
wait
(cd "$work" && grep -F "$archive" sums.txt | sha256sum --check --quiet)
unzip -qoj "$work/godot.zip" -d "$work"

GODOT=$work/Godot_v$version-stable_linux.x86_64 "$here/../pack_app.sh" "$app" ROGUE-DUELING.exe
rm "$app/web/duel-link.html" # the phone's page
cp "$here/engine.mjs" "$app/web/"
echo '{ "type": "module" }' > "$app/web/package.json"
unzip -qoj "$work/$archive" "${archive%.zip}/node.exe" "${archive%.zip}/LICENSE" -d "$app/engine"
rm -r "$work"
