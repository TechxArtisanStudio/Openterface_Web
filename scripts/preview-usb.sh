#!/usr/bin/env bash
# Serve the USB web app production build so it can be opened from a browser
# on another machine (e.g. over SSH port-forwarding or on the LAN).
#
# Usage:
#   scripts/preview-usb.sh [--build] [port]
#
# Options:
#   --build   run `npm run build:usb` before serving
#   port      port for the preview server (default: 4173)
#
# Environment:
#   HOST      interface to bind (default: 0.0.0.0; use 127.0.0.1 for local only)
set -euo pipefail

BUILD=0
PORT=4173
for arg in "$@"; do
  case "$arg" in
    --build) BUILD=1 ;;
    ''|*[!0-9]*) echo "usage: $0 [--build] [port]" >&2; exit 2 ;;
    *) PORT="$arg" ;;
  esac
done

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST="${HOST:-0.0.0.0}"

cd "$ROOT"

if [ "$BUILD" -eq 1 ]; then
  npm run build:usb
fi

if [ ! -f packages/usb/dist/index.html ]; then
  echo "packages/usb/dist/index.html not found - run 'npm run build:usb' (or pass --build)" >&2
  exit 1
fi

VITE_BIN="$ROOT/node_modules/.bin/vite"
if [ ! -x "$VITE_BIN" ]; then
  echo "vite not found in node_modules - run 'npm install' first" >&2
  exit 1
fi

cd packages/usb
echo "Serving packages/usb/dist on http://$HOST:$PORT (Ctrl+C to stop)"
exec "$VITE_BIN" preview --host "$HOST" --port "$PORT" --strictPort
