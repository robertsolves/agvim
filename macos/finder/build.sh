#!/usr/bin/env bash
# Builds agvim's Finder extension from this folder, installs it to ~/Applications and
# turns it on. It needs only the Xcode Command Line Tools, which Homebrew needs too,
# and is signed for this Mac alone (no developer account). install.sh runs this.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
FORCE=0
[ "${1:-}" = --force ] && FORCE=1
EXTENSION_ID=io.github.robertsolves.agvim.finder.extension
INSTALLED="$HOME/Applications/agvim Finder.app"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

is_fresh() {
  local bin
  for bin in \
    "$INSTALLED/Contents/MacOS/agvim-finder" \
    "$INSTALLED/Contents/PlugIns/agvim-extension.appex/Contents/MacOS/agvim-extension" \
    "$INSTALLED/Contents/Helpers/AgVim.app/Contents/MacOS/agvim-notify"; do
    [ -x "$bin" ] || return 1
    for src in App.swift Extension.swift Notify.swift App-Info.plist Extension-Info.plist Notify-Info.plist Extension.entitlements AppIcon.icns menu-icon.png; do
      [ "$src" -nt "$bin" ] && return 1
    done
  done
  return 0
}

if [ "$FORCE" = 0 ] && is_fresh; then
  exit 0
fi

SDK="$(xcrun --show-sdk-path)"
TARGET="$(uname -m)-apple-macos13.0"
BUILD_ROOT="$(mktemp -d)"
trap 'rm -rf "$BUILD_ROOT"' EXIT
BUILD="$BUILD_ROOT/agvim Finder.app"
APPEX="$BUILD/Contents/PlugIns/agvim-extension.appex"
NOTIFY="$BUILD/Contents/Helpers/AgVim.app" # AgVim's notifications (Notify.swift)

mkdir -p "$BUILD/Contents/MacOS" "$APPEX/Contents/MacOS"
cp App-Info.plist "$BUILD/Contents/Info.plist"
cp Extension-Info.plist "$APPEX/Contents/Info.plist"
mkdir -p "$BUILD/Contents/Resources" "$APPEX/Contents/Resources" "$NOTIFY/Contents/MacOS" "$NOTIFY/Contents/Resources"
cp Notify-Info.plist "$NOTIFY/Contents/Info.plist"
cp AppIcon.icns "$BUILD/Contents/Resources/"
cp AppIcon.icns "$NOTIFY/Contents/Resources/"
cp AppIcon.icns menu-icon.png "$APPEX/Contents/Resources/"

# Compile the three independent Swift targets in parallel.
swiftc -O -target "$TARGET" -sdk "$SDK" -module-name main App.swift -o "$BUILD/Contents/MacOS/agvim-finder" &
p1=$!
swiftc -O -target "$TARGET" -sdk "$SDK" -parse-as-library -application-extension \
  -module-name agvim_extension Extension.swift \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -o "$APPEX/Contents/MacOS/agvim-extension" &
p2=$!
swiftc -O -target "$TARGET" -sdk "$SDK" -module-name main Notify.swift -o "$NOTIFY/Contents/MacOS/agvim-notify" &
p3=$!
wait "$p1" "$p2" "$p3"

codesign --force --sign - "$NOTIFY"
codesign --force --sign - --entitlements Extension.entitlements "$APPEX"
codesign --force --sign - "$BUILD"

[ "${AGVIM_NO_SYSTEM:-0}" = 1 ] || pkill -x agvim-extension || true
rm -rf "$INSTALLED"
mkdir -p "$(dirname "$INSTALLED")"
cp -R "$BUILD" "$INSTALLED"

# What the sandboxed extension runs. Non-interactive login shell avoids hanging on
# prompts or auto-tmux in ~/.zshrc.
scripts="$HOME/Library/Application Scripts/$EXTENSION_ID"
mkdir -p "$scripts"
cat >"$scripts/run" <<'SCRIPT'
#!/bin/zsh
action="$1"
shift
exec /bin/zsh -lc '"$HOME/.local/bin/agvim" _project "$@"' agvim "finder-$action" "$@" >/dev/null 2>&1
SCRIPT
chmod +x "$scripts/run"

if [ "${AGVIM_NO_SYSTEM:-0}" != 1 ]; then
  "$LSREGISTER" -f -R -trusted "$INSTALLED"
  pluginkit -a "$INSTALLED/Contents/PlugIns/agvim-extension.appex"
  pluginkit -e use -i "$EXTENSION_ID"
fi
