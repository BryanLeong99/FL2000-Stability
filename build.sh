#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/source"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo "Build on an Apple Silicon Mac (native arm64 Terminal). This package is source code." >&2
  exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
  echo "Install Apple Command Line Tools with: xcode-select --install" >&2
  exit 1
fi
BREW_EXEC="$(command -v brew || true)"
if [[ -z "$BREW_EXEC" && -x /opt/homebrew/bin/brew ]]; then BREW_EXEC=/opt/homebrew/bin/brew; fi
if [[ -z "$BREW_EXEC" ]]; then
  echo "Homebrew is required for libusb. Install from https://brew.sh, then run brew install libusb." >&2
  exit 1
fi
USB_PREFIX="$("$BREW_EXEC" --prefix libusb)"
if [[ ! -f "$USB_PREFIX/include/libusb-1.0/libusb.h" || ! -f "$USB_PREFIX/lib/libusb-1.0.dylib" ]]; then
  echo "Run: $BREW_EXEC install libusb" >&2
  exit 1
fi
make USB_PREFIX="$USB_PREFIX" check
make USB_PREFIX="$USB_PREFIX" app
echo "Built: $PWD/FL2000 Stability.app"
echo "Before opening, disconnect Fresco, quit other FL2000 apps and pause the original Fresco driver (see README)."
