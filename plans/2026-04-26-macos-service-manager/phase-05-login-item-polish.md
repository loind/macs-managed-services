# Phase 5: Login Item + Polish

## Goal
Auto-start at login + app polish cuối cùng.

**Không cần test phase** — phụ thuộc system API khó test.

## Files

### 1. `Sources/ServiceManager/LoginItem/LoginItemManager.swift`
- `enableLoginItem()` → `SMAppService.mainApp.register()`
- `disableLoginItem()` → `SMAppService.mainApp.unregister()`
- `isEnabled()` → Bool

### 2. `Sources/ServiceManager/Config/ConfigWatcher.swift` (deferred từ Phase 1)
- `DispatchSourceFileSystemObject` monitor file change
- Closure callback khi file thay đổi
- Debounce 500ms — tránh reload nhiều lần khi edit

### 3. `Sources/ServiceManager/App.swift` (Update)
- Menu item: "Enable Login Item" toggle
- Auto-start services marked `auto_start: true` khi app launch (trong `.task` modifier)
- Kết nối ConfigWatcher → reload services list khi config file thay đổi

### 4. `scripts/build-app.sh` (Update)
- Thêm codesign với entitlements file:
  `codesign --entitlements Sources/ServiceManager/ServiceManager.entitlements --force -s - .build/debug/ServiceManager.app`

## Verification
- Toggle login item → check System Settings → Login Items
- App launch → auto-start services chạy tự động
- Edit config file → menu tự động cập nhật
- App build + run smooth từ đầu đến cuối
