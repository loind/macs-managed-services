#!/bin/bash
# Post-build: install app icon into the built app bundle
set -e

BUILD_DIR=".build/arm64-apple-macosx/debug"
APP_BUNDLE="${BUILD_DIR}/ServiceManager.app"
ICON_SRC="Sources/ServiceManager/Resources/AppIcon.icns"
RESOURCES_DIR="${APP_BUNDLE}/Contents/Resources"

if [ ! -f "$ICON_SRC" ]; then
    echo "Warning: AppIcon.icns not found at $ICON_SRC, skipping icon install"
    exit 0
fi

mkdir -p "$RESOURCES_DIR"
cp "$ICON_SRC" "$RESOURCES_DIR/AppIcon.icns"

# Update Info.plist to reference the icon
INFO_PLIST="${APP_BUNDLE}/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon.icns" "$INFO_PLIST" 2>/dev/null || \
/usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon.icns" "$INFO_PLIST" 2>/dev/null

echo "✓ App icon installed: $RESOURCES_DIR/AppIcon.icns"
