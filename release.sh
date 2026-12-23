#!/bin/sh
# Makes the files for a GitHub release in dist/release: a DMG, a ZIP and their checksums.
# The app runs on Apple silicon and Intel. The version comes from Info.plist.
set -eu
cd "$(dirname "$0")"
DRACULA_ARCHS="--arch arm64 --arch x86_64" ./build.sh
APP=dist/Dracula.app
OUT=dist/release
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
codesign --verify --deep --strict "$APP"
case $(lipo -archs "$APP/Contents/MacOS/Dracula") in *x86_64*arm64*|*arm64*x86_64*) ;; *) echo "Not built for both kinds of Mac." >&2; exit 1 ;; esac

rm -rf "$OUT"; mkdir -p "$OUT"
ditto -c -k --keepParent "$APP" "$OUT/Dracula-$VERSION.zip"
STAGE=$(mktemp -d); trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/Dracula.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "Dracula $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$OUT/Dracula-$VERSION.dmg"
cd "$OUT"
shasum -a 256 "Dracula-$VERSION.dmg" "Dracula-$VERSION.zip" | tee SHA256SUMS.txt
