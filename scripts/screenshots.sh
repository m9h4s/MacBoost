#!/bin/bash
# Takes the README screenshots of the real app, one after another.
# For each one: prepare the window, press Return, go to MacBoost, click its window.
set -uo pipefail
cd "$(dirname "$0")/.."
out="docs/screenshots"
mkdir -p "$out"

shoot() {
  local file="$out/$1.png"
  echo ""
  echo "[$1]  $2"
  read -r -p "Press Return when ready (s = skip): " answer
  [ "$answer" = "s" ] && return
  echo "You have 5 seconds to switch to MacBoost. Then click the window (Esc cancels)."
  sleep 5
  if screencapture -i -W "$file" && [ -f "$file" ]; then
    # Retina captures are large; 1800 px is plenty for GitHub.
    width="$(sips -g pixelWidth "$file" | awk '/pixelWidth/ {print $2}')"
    [ "${width:-0}" -gt 1800 ] && sips --resampleWidth 1800 "$file" > /dev/null
    echo "Saved $file"
  else
    echo "Not saved. Run the script again to retry."
  fi
}

echo "App names in the list will be public. Hide any you do not want to show:"
echo "right-click the item and choose \"Never show this again\"."

shoot cleaner-light "Cleaner screen, English, Light appearance, after a scan"
shoot cleaner-dark  "Cleaner screen, English, Dark appearance"
shoot menu-bar      "Open the menu bar panel during the 5 seconds"
shoot system        "System screen"
shoot large-files   "Large files screen (check that no private file name is visible)"
shoot persian       "Cleaner screen with the language set to Persian"

echo ""
missing=0
for name in cleaner-light cleaner-dark menu-bar system large-files persian; do
  [ -f "$out/$name.png" ] || { echo "Missing: $out/$name.png"; missing=1; }
done
[ "$missing" = 0 ] && echo "All six screenshots are ready."
echo "If Terminal was not allowed to record the screen, turn it on in"
echo "System Settings > Privacy & Security > Screen Recording, then run this again."
