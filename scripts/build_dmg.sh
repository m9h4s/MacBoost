#!/bin/bash
# Builds a universal (Apple Silicon + Intel) app and packs it into dist/MacBoost.dmg
set -euo pipefail
cd "$(dirname "$0")/.."
xcodebuild -project mhsMacBoost.xcodeproj -scheme mhsMacBoost -configuration Release \
  -derivedDataPath build ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" DEVELOPMENT_TEAM="" build

mkdir -p dist
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "build/Build/Products/Release/mhsMacBoost.app" "$stage/MacBoost.app"
ln -s /Applications "$stage/Applications"
hdiutil create -volname "MacBoost" -srcfolder "$stage" -ov -format UDZO dist/MacBoost.dmg
echo "Created dist/MacBoost.dmg"
