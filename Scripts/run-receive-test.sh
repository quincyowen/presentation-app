#!/bin/sh
# Receive the two default NDI outputs for a measured window.
# The app must already be running.
set -eu
cd "$(dirname "$0")/.."
SECONDS="${1:-600}"
mkdir -p logs
BIN=".build/out/Products/Debug/ndi-receive-test"
if [ ! -x "$BIN" ]; then
  BIN=".build/out/Products/Release/ndi-receive-test"
fi
"$BIN" --seconds "$SECONDS" --sources "Main,Lower third" --json "logs/receive-${SECONDS}s.json"
echo "Wrote logs/receive-${SECONDS}s.json"
