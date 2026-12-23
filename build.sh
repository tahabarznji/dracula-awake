#!/bin/sh
# Builds dist/Dracula.app. Pass "install" to also copy it to /Applications.
set -eu
cd "$(dirname "$0")"
ARCHS=${DRACULA_ARCHS:-}      # empty: only this Mac's kind, which is faster
swift build -c release $ARCHS
APP=dist/Dracula.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release $ARCHS --show-bin-path)/Dracula" "$APP/Contents/MacOS/"
strip -S -x "$APP/Contents/MacOS/Dracula"     # drops debug info, which holds folder paths of this Mac
cp Info.plist "$APP/Contents/"
cp helper/dracula-lid.sh helper/install.sh "$APP/Contents/Resources/"
SET=.build/AppIcon.iconset
rm -rf "$SET"; mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon.png --out "$SET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) assets/icon.png --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"
echo "Built $PWD/$APP"
if [ "${1:-}" = install ]; then ditto "$APP" /Applications/Dracula.app; touch /Applications/Dracula.app; echo "Installed in /Applications"; fi
