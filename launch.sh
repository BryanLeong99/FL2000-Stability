#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ "$(uname -s)" == Darwin ]] || { echo "Run on macOS." >&2; exit 1; }
[[ -d "source/FL2000 Stability.app" ]] || { echo "Run ./build.sh first." >&2; exit 1; }
if pgrep -x fl2000_display >/dev/null || pgrep -x fl2000_daemon >/dev/null; then
  echo "Original Fresco process still running. Disconnect adapter, then run ./legacy-driver.sh pause." >&2
  exit 1
fi
if pgrep -x FL2000Display >/dev/null; then
  echo "Another FL2000 app is already running. Quit it before launching this copy." >&2; exit 1
fi
open "source/FL2000 Stability.app"
