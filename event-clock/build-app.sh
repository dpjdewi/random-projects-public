#!/bin/bash
# Builds "Event Clock.app" next to this script. Run it once on your Mac:
#
#     cd event-clock && ./build-app.sh
#
# Then double-click "Event Clock.app" (or drag it to /Applications / the Dock).
# The app opens index.html in a chromeless, fullscreen browser window using
# Chrome/Chromium/Brave/Edge if installed, otherwise your default browser.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="$HERE/Event Clock.app"
CONTENTS="$APP/Contents"

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"

cp "$HERE/index.html" "$CONTENTS/Resources/index.html"

# ---- launcher ---------------------------------------------------------------
cat > "$CONTENTS/MacOS/EventClock" <<'LAUNCHER'
#!/bin/bash
DIR="$(cd "$(dirname "$0")/../Resources" && pwd)"
URL="file://$DIR/index.html"
PROFILE="$HOME/Library/Application Support/EventClock"

# Chromium-family browsers support --app (no tabs/toolbar) + --start-fullscreen.
# A private --user-data-dir means this always launches as its own instance, so the
# flags are honoured even if the browser is already open for normal browsing.
for BROWSER in \
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  "/Applications/Chromium.app/Contents/MacOS/Chromium" \
  "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser" \
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
  "/Applications/Arc.app/Contents/MacOS/Arc" \
  "/Applications/Vivaldi.app/Contents/MacOS/Vivaldi"
do
  if [ -x "$BROWSER" ]; then
    exec "$BROWSER" \
      --user-data-dir="$PROFILE" \
      --app="$URL" \
      --start-fullscreen \
      --no-first-run --no-default-browser-check --disable-session-crashed-bubble \
      --disable-features=TranslateUI \
      >/dev/null 2>&1
  fi
done

# Fallback: default browser (press F or double-click the clock for fullscreen).
exec open "$URL"
LAUNCHER
chmod +x "$CONTENTS/MacOS/EventClock"

# ---- Info.plist -------------------------------------------------------------
cat > "$CONTENTS/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>            <string>Event Clock</string>
  <key>CFBundleDisplayName</key>     <string>Event Clock</string>
  <key>CFBundleIdentifier</key>      <string>local.eventclock</string>
  <key>CFBundleVersion</key>         <string>1.0</string>
  <key>CFBundleShortVersionString</key> <string>1.0</string>
  <key>CFBundlePackageType</key>     <string>APPL</string>
  <key>CFBundleExecutable</key>      <string>EventClock</string>
  <key>CFBundleIconFile</key>        <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>  <string>10.13</string>
  <key>NSHighResolutionCapable</key> <true/>
</dict>
</plist>
PLIST

# ---- icon (best effort; app works fine without it) --------------------------
if command -v qlmanage >/dev/null && command -v iconutil >/dev/null && command -v sips >/dev/null; then
  TMP="$(mktemp -d)"
  ICONSET="$TMP/AppIcon.iconset"
  mkdir -p "$ICONSET"
  if qlmanage -t -s 1024 -o "$TMP" "$HERE/icon.svg" >/dev/null 2>&1 && [ -f "$TMP/icon.svg.png" ]; then
    for SIZE in 16 32 128 256 512; do
      sips -z $SIZE $SIZE "$TMP/icon.svg.png" --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null
      DOUBLE=$((SIZE*2))
      sips -z $DOUBLE $DOUBLE "$TMP/icon.svg.png" --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
    done
    iconutil -c icns "$ICONSET" -o "$CONTENTS/Resources/AppIcon.icns" 2>/dev/null || true
  fi
  rm -rf "$TMP"
fi

# Built locally, so there's no quarantine flag and Gatekeeper won't complain.
touch "$APP"
echo "Built: $APP"
echo "Double-click it, or: open \"$APP\""
