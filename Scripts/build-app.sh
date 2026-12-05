#!/bin/sh
# Build PresentationApp and wrap it in a macOS app bundle.
# Does not install anything outside the repo.
set -eu
cd "$(dirname "$0")/.."
swift build -c release
BIN_DIR=".build/out/Products/Release"
if [ ! -d "$BIN_DIR" ]; then
  BIN_DIR=".build/release"
fi
APP="build/PresentationApp.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/PresentationApp" "$BIN_DIR/ndi-sender" "$BIN_DIR/ndi-receiver" "$BIN_DIR/ndi-receive-test" "$BIN_DIR/presentation-mcp" "$APP/Contents/MacOS/"
# SwiftPM puts module resources beside the binary. The Bible text is one of those bundles.
for bundle in "$BIN_DIR"/*.bundle; do
  if [ -d "$bundle" ]; then
    cp -R "$bundle" "$APP/Contents/Resources/"
  fi
done
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>PresentationApp</string>
  <key>CFBundleIdentifier</key><string>com.quincyowen.presentation</string>
  <key>CFBundleName</key><string>Presentation</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticTermination</key><false/>
  <key>NSSupportsSuddenTermination</key><false/>
  <key>NSLocalNetworkUsageDescription</key>
  <string>Presentation discovers and sends NDI video on the local network.</string>
  <key>NSBonjourServices</key>
  <array>
    <string>_ndi._tcp</string>
  </array>
  <key>NSCameraUsageDescription</key>
  <string>Presentation can use a camera or capture device as a live input when you select one.</string>
</dict>
</plist>
PLIST
echo "Built $APP"
