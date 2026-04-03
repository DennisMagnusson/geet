#!/bin/bash
set -e

# GitVision Export Script
# Creates a proper macOS .app bundle from the compiled binary

echo "=== GitVision Export Script ==="
echo "Creating .app bundle..."

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Ensure binary exists
if [ ! -f "build/GitVision" ]; then
    echo "Binary not found. Building first..."
    ./build.sh
fi

# Create .app bundle structure
APP_BUNDLE="build/GitVision.app"
rm -rf "$APP_BUNDLE"

mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Copy binary
cp build/GitVision "$APP_BUNDLE/Contents/MacOS/GitVision"

# Create Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>GitVision</string>
    <key>CFBundleIdentifier</key>
    <string>com.gitvision.app</string>
    <key>CFBundleName</key>
    <string>GitVision</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

# Make binary executable
chmod +x "$APP_BUNDLE/Contents/MacOS/GitVision"

echo "✓ .app bundle created at: $APP_BUNDLE"
echo ""
echo "To run the app:"
echo "  open $APP_BUNDLE"
echo ""
echo "Or to run with args:"
echo "  open -a $APP_BUNDLE"
