# Phase 0: Project Scaffolding

## Goal
Tạo Swift Package cấu trúc app bundle, build được `.app` chạy được với menubar icon.

**Challenge:** Pure SPM không support custom `Info.plist` hoặc `.entitlements` trực tiếp. Solution: build `.app` qua SPM, sau đó inject Info.plist + codesign thủ công.

## Files to Create

### 1. `Package.swift`
Swift Package manifest với:
- Product: `.executableTarget` cho macOS app
- Dependency: `Yams` (YAML parser)
- Test target cho unit tests
- macOS deployment target: 14.0
- Product type = `.executableTarget` (NOT `.app` — SPM không hỗ trợ `.app` product)

### 2. `Sources/ServiceManager/App.swift`
Entry point với `@main`:
```swift
import SwiftUI

@main
struct ServiceManagerApp: App {
    var body: some Scene {
        MenuBarExtra("Service Manager", systemImage: "gearshape") {
            Text("Service Manager")
            Divider()
            Text("No services configured")
                .foregroundStyle(.secondary)
        }
    }
}
```

### 3. `scripts/build-app.sh`
Post-build script để tạo app bundle hoàn chỉnh từ SPM binary:
```bash
#!/bin/bash
# Tạo .app structure từ SPM binary + inject Info.plist
APP_NAME="ServiceManager"
BUILD_DIR=".build/debug"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
CONTENTS="${APP_BUNDLE}/Contents"
MACOS="${CONTENTS}/MacOS"
RESOURCES="${CONTENTS}/Resources"

# Tạo directories
mkdir -p "$MACOS" "$RESOURCES"

# Copy binary
cp "${BUILD_DIR}/${APP_NAME}" "$MACOS/"

# Tạo Info.plist
cat > "${CONTENTS}/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>vn.mobio.servicemanager</string>
    <key>CFBundleName</key>
    <string>ServiceManager</string>
    <key>CFBundleExecutable</key>
    <string>ServiceManager</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSUIElement</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
</dict>
</plist>
EOF

echo "App bundle created at ${APP_BUNDLE}"
```

### 4. `Sources/ServiceManager/ServiceManager.entitlements`
Entitlements file — disable sandbox để spawn child processes:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <false/>
</dict>
</plist>
```

### 5. `Tests/ServiceManagerTests/ConfigParserTests.swift`
Placeholder test file — sẽ viết ở Phase 1.

### 6. `Tests/ServiceManagerTests/ProcessManagerTests.swift`
Placeholder test file — sẽ viết ở Phase 2.

### 7. `.gitignore`
Standard Swift ignores: `.build/`, `.swiftpm/`, `*.xcodeproj`, `DerivedData/`

## Verification
```bash
swift build
bash scripts/build-app.sh
open .build/debug/ServiceManager.app  # menubar icon xuất hiện
```

## Notes
- Pure SPM build → binary, sau đó wrap thành `.app` bằng script
- `LSUIElement=true` → app không hiện dock icon, chỉ có menubar
- Không cần App Store distribution → không cần sandbox, không cần provisioning profile
