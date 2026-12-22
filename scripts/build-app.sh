#!/bin/sh
# Builds OrcaAlerts.app and installs it into the folder given, ~/Applications by default.
set -eu
dest=${1:-$HOME/Applications}
cd "$(dirname "$0")/.."

swift build -c release
app=.build/OrcaAlerts.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp .build/release/OrcaAlerts "$app/Contents/MacOS/OrcaAlerts"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.gsajith.OrcaAlerts</string>
    <key>CFBundleName</key>
    <string>OrcaAlerts</string>
    <key>CFBundleExecutable</key>
    <string>OrcaAlerts</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

codesign --force --sign - --identifier com.gsajith.OrcaAlerts "$app"

mkdir -p "$dest"
rm -rf "$dest/OrcaAlerts.app"
cp -R "$app" "$dest/OrcaAlerts.app"
echo "Installed $dest/OrcaAlerts.app"
