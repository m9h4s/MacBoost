#!/bin/bash
# One command that answers "does it work on this Mac?"
#   1. tests the cleaning engine in a temporary folder
#   2. builds the app
#   3. opens it and checks that it stays open
# Nothing is cleaned. Everything is written to check-log.txt
set -uo pipefail
cd "$(dirname "$0")/.."
log="$PWD/check-log.txt"
: > "$log"

say() { echo "$@" | tee -a "$log"; }
stop() {
  say ""
  say "FAILED: $1"
  say "Send this file to get it fixed: $log"
  exit 1
}

say "macOS $(sw_vers -productVersion), $(uname -m)"
if ! xcodebuild -version >> "$log" 2>&1; then
  stop "Xcode is not ready. Install Xcode, open it once, then run:
  sudo xcode-select -s /Applications/Xcode.app"
fi

say "1/3  Testing the cleaning engine..."
bash scripts/test.sh >> "$log" 2>&1 || { grep -E "error:|FAIL" "$log" | head -20; stop "engine tests"; }
say "     passed"

say "2/3  Building the app (a few minutes the first time)..."
xcodebuild -project mhsMacBoost.xcodeproj -scheme mhsMacBoost -configuration Release \
  -derivedDataPath build CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" DEVELOPMENT_TEAM="" \
  build >> "$log" 2>&1 || { grep "error:" "$log" | sort -u | head -20; stop "build"; }
say "     passed"

say "3/3  Opening the app..."
app="$PWD/build/Build/Products/Release/mhsMacBoost.app"
open -n "$app" >> "$log" 2>&1 || stop "the app did not open"
sleep 8
pgrep -f "$app/Contents/MacOS/mhsMacBoost" > /dev/null || stop "the app closed by itself"
say "     passed"
say ""
say "ALL GOOD. The app is here: $app"
