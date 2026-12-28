#!/bin/zsh
# Builds Unclaimed for Windows and Mac. Usage: tools/build.sh 0.6 [output folder]
# Works on a copy, so the project itself is never changed. Needs Godot's export files for the same Godot version.
set -e
V=${1:?Give a version, for example 0.6}
GAME="${0:A:h}/.."; GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}; WORK=$(mktemp -d); OUT="${2:-$GAME/../Builds/Unclaimed $V}"
mkdir -p "$OUT"; OUT="${OUT:A}"; mkdir -p "$WORK/win" "$WORK/mac"
rsync -a --exclude .git "$GAME/" "$WORK/game/"
cd "$WORK/game"
# ---- settings only for the build ----
python3 - "$V" <<'P'
import sys
v = sys.argv[1]; s = open('project.godot').read()
s = s.replace('config/name="Unclaimed"', 'config/name="Unclaimed"\nconfig/version="%s"' % v, 1)
s = s.replace('[rendering]\n', '[rendering]\n\ntextures/vram_compression/import_etc2_astc=true', 1); open('project.godot', 'w').write(s)
base = '''[preset.%d]

name="%s"
platform="%s"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="tests/*,tools/*,*.md"
export_path=""

[preset.%d.options]

%s
'''
win = '''binary_format/embed_pck=true
binary_format/architecture="x86_64"
texture_format/s3tc_bptc=true
codesign/enable=false
application/modify_resources=false'''
mac = '''binary_format/architecture="universal"
application/bundle_identifier="com.unclaimed.game"
application/short_version="%s"
application/version="%s"
application/min_macos_version_x86_64="10.13"
application/min_macos_version_arm64="11.00"
codesign/codesign=1
notarization/notarization=0
texture_format/s3tc_bptc=true
texture_format/etc2_astc=true''' % (v, v)
open('export_presets.cfg', 'w').write(base % (0, 'Windows', 'Windows Desktop', 0, win) + '\n' + base % (1, 'Mac', 'macOS', 1, mac))
P
# ---- build ----
"$GODOT" --headless --path . --import > "$WORK/import.txt" 2>&1 || true
"$GODOT" --headless --path . --export-release Windows "$WORK/win/Unclaimed.exe" > "$WORK/win.txt" 2>&1 || { tail -20 "$WORK/win.txt"; exit 1; }
"$GODOT" --headless --path . --export-release Mac "$WORK/mac/Unclaimed.app" > "$WORK/mac.txt" 2>&1 || { tail -20 "$WORK/mac.txt"; exit 1; }
grep -hiE "error" "$WORK/win.txt" "$WORK/mac.txt" | head -5 || true
# ---- pack, with the credits ----
cp CREDITS.md "$WORK/win/Credits.txt"; cp CREDITS.md "$WORK/mac/Credits.txt"
cp LICENCES.txt "$WORK/win/Licences.txt"; cp LICENCES.txt "$WORK/mac/Licences.txt"
(cd "$WORK/win" && ditto -c -k --norsrc . "$OUT/Unclaimed-$V-Windows.zip")
(cd "$WORK/mac" && ditto -c -k . "$OUT/Unclaimed-$V-Mac.zip")
ls -la "$OUT"; echo "work folder: $WORK"
