#!/usr/bin/env bash
# Builds AgVim.app and AgVim.dmg, to download and install, in dist/ (gitignored).
# The app holds a copy of this repo; its first launch installs from that.
#
#   macos/bundle.sh             the app and the .dmg
#   macos/bundle.sh --app-only  just the app (install.sh uses this)
#
# Signed for this Mac alone by default, so people who download it must allow it once:
# System Settings > Privacy & Security > Open Anyway. To avoid that, set
# AGVIM_SIGN_IDENTITY to a Developer ID certificate, then notarize the .dmg.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$ROOT/dist"
APP="$DIST/AgVim.app"
PAYLOAD="$APP/Contents/Resources/agvim"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$PAYLOAD"
cp "$ROOT/macos/app/Info.plist" "$APP/Contents/Info.plist"
if [ -n "${AGVIM_VERSION:-}" ]; then
  plutil -replace CFBundleShortVersionString -string "$AGVIM_VERSION" "$APP/Contents/Info.plist"
  plutil -replace CFBundleVersion -string "$AGVIM_VERSION" "$APP/Contents/Info.plist"
fi
cp "$ROOT/macos/app/launcher" "$APP/Contents/MacOS/AgVim"
cp "$ROOT/macos/finder/AppIcon.icns" "$APP/Contents/Resources/"
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git -C "$ROOT" ls-files -co --exclude-standard -z |
    while IFS= read -r -d '' file; do
      if [ -e "$ROOT/$file" ] || [ -L "$ROOT/$file" ]; then
        printf '%s\0' "$file"
      fi
    done | tar -C "$ROOT" --null -T - -cf - | tar -xf - -C "$PAYLOAD"
else
  # A copy made from this app: no git yet, and nothing here to leave out.
  (cd "$ROOT" && tar --exclude ./dist --exclude ./saved-projects -cf - .) | tar -xf - -C "$PAYLOAD"
fi
if [ -n "${AGVIM_SIGN_IDENTITY:-}" ] && [ "$AGVIM_SIGN_IDENTITY" != "-" ]; then
  codesign --force --options runtime --timestamp --sign "$AGVIM_SIGN_IDENTITY" "$APP"
else
  codesign --force --sign - "$APP" >/dev/null 2>&1
fi
echo "$APP"

[ "${1:-}" = --app-only ] && exit 0

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "$DIST/AgVim.dmg"
hdiutil create -quiet -volname AgVim -srcfolder "$STAGE" -format UDZO "$DIST/AgVim.dmg"
echo "$DIST/AgVim.dmg"
