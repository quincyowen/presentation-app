#!/bin/sh
# Release-build Presentation, wrap it as an app, ad-hoc sign it, and install it
# where a double-click can find it.
set -eu
cd "$(dirname "$0")/.."

swift build -c release

BIN_DIR=".build/out/Products/Release"
if [ ! -d "$BIN_DIR" ]; then
  BIN_DIR=".build/release"
fi
for tool in PresentationApp ndi-sender ndi-receiver ndi-receive-test presentation-mcp; do
  if [ ! -x "$BIN_DIR/$tool" ]; then
    echo "Missing $BIN_DIR/$tool" >&2
    exit 1
  fi
done

APP="$HOME/Applications/PresentationApp Prototype.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/PresentationApp" "$BIN_DIR/ndi-sender" "$BIN_DIR/ndi-receiver" "$BIN_DIR/ndi-receive-test" "$BIN_DIR/presentation-mcp" "$APP/Contents/MacOS/"
# SwiftPM resource bundles (PresentationApp_PresentationApp, PresentationApp_BibleText, ...)
# sit beside the binary. Bundle.module looks for them in Contents/Resources of the .app.
# Copy every one, before signing, or the app crashes at launch in BibleCorpus.load.
copied=0
for bundle in "$BIN_DIR"/*.bundle; do
  [ -d "$bundle" ] || continue
  cp -R "$bundle" "$APP/Contents/Resources/"
  copied=$((copied + 1))
done
if [ "$copied" -eq 0 ] || [ ! -d "$APP/Contents/Resources/PresentationApp_BibleText.bundle" ]; then
  echo "Missing SwiftPM resource bundles in $BIN_DIR (need PresentationApp_BibleText.bundle)" >&2
  exit 1
fi

ICON_SRC="$(mktemp -t presentation-icon).png"
ICONSET="$(mktemp -d -t presentation-iconset)/AppIcon.iconset"
ICON_BIN="$(mktemp -d -t presentation-iconbin)/make-prototype-icon"
mkdir -p "$ICONSET"
swiftc -framework AppKit -o "$ICON_BIN" Scripts/make-prototype-icon.swift
"$ICON_BIN" "$ICON_SRC"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$ICON_SRC" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$ICON_SRC" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>PresentationApp</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>com.quincyowen.presentation.prototype</string>
  <key>CFBundleName</key><string>Presentation</string>
  <key>CFBundleDisplayName</key><string>PresentationApp Prototype</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.entertainment</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticTermination</key><false/>
  <key>NSSupportsSuddenTermination</key><false/>
  <key>NSLocalNetworkUsageDescription</key>
  <string>Presentation discovers and sends NDI video on the local network.</string>
  <key>NSBonjourServices</key>
  <array>
    <string>_ndi._tcp</string>
  </array>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key><string>com.quincyowen.presentation.prototype</string>
      <key>CFBundleURLSchemes</key>
      <array><string>presentation</string></array>
    </dict>
  </array>
  <key>NSCameraUsageDescription</key>
  <string>Presentation can use a camera or capture device as a live input when you select one.</string>
</dict>
</plist>
PLIST

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
# Nested resource bundles must be valid bundles; ad-hoc sign the whole app last so every
# resource is sealed.
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Installed $APP"
