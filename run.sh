#!/bin/bash
set -e

# GitVision Run Script
# Runs the compiled GitVision app

echo "=== GitVision Run Script ==="

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

BINARY_PATH="$SCRIPT_DIR/build/GitVision"

# Check if the binary exists
if [ ! -f "$BINARY_PATH" ]; then
    echo "Binary not found at: $BINARY_PATH"
    echo "Building first..."
    ./build.sh
fi

echo "Launching GitVision..."
"$BINARY_PATH" &
APP_PID=$!

echo "GitVision launched with PID: $APP_PID"
echo ""
echo "To stop the app, run: kill $APP_PID"
