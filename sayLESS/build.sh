#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="sayLESS"
BUILD_DIR="$SCRIPT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$SCRIPT_DIR/Info.plist" "$CONTENTS_DIR/Info.plist"

ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macosx12.0"

echo "Compiling $APP_NAME for $TARGET..."
swiftc \
  -parse-as-library \
  -target "$TARGET" \
  -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -framework SwiftUI \
  -framework AppKit \
  "$SCRIPT_DIR/SayController.swift" \
  "$SCRIPT_DIR/ContentView.swift" \
  -o "$MACOS_DIR/$APP_NAME"

chmod +x "$MACOS_DIR/$APP_NAME"

# Ad-hoc sign so macOS Monterey launches it cleanly locally
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Built: $APP_BUNDLE"
echo "Drag $APP_BUNDLE into /Applications to install."
