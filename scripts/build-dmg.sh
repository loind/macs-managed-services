#!/bin/bash
set -e

cd "$(dirname "$0")/.."

CONFIG="release"
BUILD_DIR=".build/arm64-apple-macosx/${CONFIG}"
BIN_NAME="ServiceManager"
APP_NAME="loind-services"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
DMG_DIR=".build/dmg"
DMG_STAGE="${DMG_DIR}/stage"
DMG_OUT="${DMG_DIR}/${APP_NAME}.dmg"

echo "▶ swift build -c ${CONFIG}"
swift build -c "${CONFIG}"

echo "▶ assembling .app bundle (${APP_NAME}.app)"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

cp "${BUILD_DIR}/${BIN_NAME}" "${APP_BUNDLE}/Contents/MacOS/${BIN_NAME}"

cat > "${APP_BUNDLE}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>ServiceManager</string>
    <key>CFBundleIconFile</key><string>AppIcon.icns</string>
    <key>CFBundleIdentifier</key><string>vn.mobio.loind-services</string>
    <key>CFBundleName</key><string>loind-services</string>
    <key>CFBundleDisplayName</key><string>loind-services</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

cp "Sources/ServiceManager/Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/"
cp "Sources/ServiceManager/Resources/menuicon.png" "${APP_BUNDLE}/Contents/Resources/" 2>/dev/null || true
cp "Sources/ServiceManager/Resources/yinyang.png" "${APP_BUNDLE}/Contents/Resources/" 2>/dev/null || true

RESOURCES_BUNDLE="${BUILD_DIR}/${BIN_NAME}_${BIN_NAME}.bundle"
if [ -d "${RESOURCES_BUNDLE}" ]; then
    cp -R "${RESOURCES_BUNDLE}" "${APP_BUNDLE}/Contents/Resources/"
fi

codesign --entitlements Sources/ServiceManager/ServiceManager.entitlements --force -s - "${APP_BUNDLE}"

echo "▶ staging dmg contents"
rm -rf "${DMG_DIR}"
mkdir -p "${DMG_STAGE}"
cp -R "${APP_BUNDLE}" "${DMG_STAGE}/"
ln -s /Applications "${DMG_STAGE}/Applications"

echo "▶ creating ${DMG_OUT}"
rm -f "${DMG_OUT}"
hdiutil create \
    -volname "${APP_NAME}" \
    -srcfolder "${DMG_STAGE}" \
    -ov -format UDZO \
    "${DMG_OUT}" >/dev/null

echo "✓ DMG: ${DMG_OUT}"
echo "  Mount → drag ${APP_NAME}.app sang Applications/"
