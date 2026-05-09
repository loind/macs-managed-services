# Phase 3c: Implementation — AppState + MenuBar UI

## Goal
Kết nối AppState với MenuBarExtra UI.

**Blocked by:** Phase 3b (test review approved)

## Files to Create/Modify

### 1. `Sources/ServiceManager/AppState.swift`
`@Observable` class:
- `services: [ServiceConfig]`
- `statusMap: [String: ProcessStatus]`
- `loadConfig()` → từ ConfigParser
- `startService(id: String) async`
- `stopService(id: String) async`
- `restartService(id: String) async`
- `initialize()` → load config + auto-start services

### 2. `Sources/ServiceManager/App.swift` (Update)
Full MenuBarExtra implementation:
```
⚙ Service Manager
─────────────────
● CloudCLI
  ├─ Start
  ├─ Stop
  └─ Restart
● LCP Proxy
  ├─ Start
  ├─ Stop
  └─ Restart
○ GitNexus
  ├─ Start
  ├─ Stop
  └─ Restart
─────────────────
⚙ Settings...
📄 Open Config File
─────────────────
✕ Quit
```

**Note:** `MenuBarExtra` không support inline buttons — mỗi action là nested menu item.

### 3. `Sources/ServiceManager/Views/ServiceMenuItem.swift`
View cho từng service row:
- Status dot: ● (green=running, red=failed, grey=stopped)
- Service name
- Submenu: Start / Stop / Restart

### 4. `Sources/ServiceManager/Views/StatusBarIcon.swift`
SF Symbol cho menubar: `gearshape` default, đổi thành `gearshape.fill` khi có service running

## Verification
- `swift build` → thành công
- `open .build/debug/ServiceManager.app` → menubar icon xuất hiện
- Click menu → hiện danh sách service với status đúng
