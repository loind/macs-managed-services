#!/bin/bash
set -e

cd "$(dirname "$0")/.."
BUILD_DIR=".build/arm64-apple-macosx/debug"
APP_BUNDLE="${BUILD_DIR}/ServiceManager.app"
RESOURCES_BUNDLE="${BUILD_DIR}/ServiceManager_ServiceManager.bundle"

mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/ServiceManager" "${APP_BUNDLE}/Contents/MacOS/ServiceManager"

cat > "${APP_BUNDLE}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>ServiceManager</string>
    <key>CFBundleIconFile</key><string>AppIcon.icns</string>
    <key>CFBundleIdentifier</key><string>vn.mobio.servicemanager</string>
    <key>CFBundleName</key><string>ServiceManager</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

cp "Sources/ServiceManager/Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/"

# Copy menuicon directly into app Resources root for reliable loading
cp "Sources/ServiceManager/Resources/menuicon.png" "${APP_BUNDLE}/Contents/Resources/"
cp "Sources/ServiceManager/Resources/yinyang.png" "${APP_BUNDLE}/Contents/Resources/"

if [ -d "${RESOURCES_BUNDLE}" ]; then
    cp -R "${RESOURCES_BUNDLE}" "${APP_BUNDLE}/Contents/Resources/"
fi

codesign --entitlements Sources/ServiceManager/ServiceManager.entitlements --force -s - "${APP_BUNDLE}"
echo "✓ App bundle created at ${APP_BUNDLE}"
