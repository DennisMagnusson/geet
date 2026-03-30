#!/bin/bash
set -e

# GitVision Build Script
# Builds the SwiftUI macOS app using swiftc (no Xcode required)

echo "=== GitVision Build Script ==="

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Configuration
APP_NAME="GitVision"
OUTPUT_DIR="$SCRIPT_DIR/build"
BINARY_PATH="$OUTPUT_DIR/$APP_NAME"
SDK_PATH="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
TARGET="arm64-apple-macosx14.0"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Find all Swift files
SWIFT_FILES=$(find GitVision -name "*.swift" -type f | sort)
if [ -z "$SWIFT_FILES" ]; then
    echo "Error: No Swift files found!"
    exit 1
fi

echo "Found $(echo "$SWIFT_FILES" | wc -l) Swift files"

# Compile with swiftc
echo "Compiling with swiftc..."
swiftc \
    -sdk "$SDK_PATH" \
    -target "$TARGET" \
    -I "$SDK_PATH/usr/lib/swift" \
    -L "$SDK_PATH/usr/lib/swift" \
    -swift-version 5 \
    -Xlinker -rpath -Xlinker "$SDK_PATH/usr/lib/swift" \
    $SWIFT_FILES \
    -o "$BINARY_PATH" 2>&1 | head -50

if [ $? -eq 0 ]; then
    echo "✓ Build successful!"
    echo "  Binary: $BINARY_PATH"
    echo ""
    echo "To run the app, use: ./run.sh"
else
    echo "✗ Build failed!"
    exit 1
fi
