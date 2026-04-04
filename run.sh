#!/bin/bash
set -e

# Geet Run Script
# Runs the compiled Geet app

echo "=== Geet Run Script ==="

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

BINARY_PATH="$SCRIPT_DIR/build/Geet"

# Check if the binary exists
if [ ! -f "$BINARY_PATH" ]; then
    echo "Binary not found at: $BINARY_PATH"
    echo "Building first..."
    ./build.sh
fi

echo "Launching Geet..."
"$BINARY_PATH" &
APP_PID=$!

echo "Geet launched with PID: $APP_PID"
echo ""
echo "To stop the app, run: kill $APP_PID"
