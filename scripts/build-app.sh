#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app=build/Baton.app
archs=(--arch arm64 --arch x86_64)
VERSION="${VERSION:-$(git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//' || true)}"
VERSION="${VERSION:-0.0.0}"
build_number="$(git rev-list --count HEAD 2>/dev/null || echo 1)"

swift build -c release --product Baton "${archs[@]}"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build -c release "${archs[@]}" --show-bin-path)/Baton" "$app/Contents/MacOS/Baton"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/Baton.icns "$app/Contents/Resources/Baton.icns"
/usr/libexec/PlistBuddy \
  -c "Set :CFBundleShortVersionString $VERSION" \
  -c "Set :CFBundleVersion $build_number" \
  "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Built $app ($VERSION, build $build_number)"

if [[ "${1:-}" == "--install" ]]; then
  osascript -e 'quit app "Baton"' 2>/dev/null || true
  rm -rf /Applications/Baton.app
  cp -R "$app" /Applications/
  echo "Installed /Applications/Baton.app"
  open /Applications/Baton.app
fi
