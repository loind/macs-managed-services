# Plan: macOS Menubar Service Manager

## Chosen Approach

- **UI:** SwiftUI `MenuBarExtra` — native macOS menubar app
- **Process:** `Foundation.Process` — spawn, monitor, terminate child processes
- **Config:** YAML file (`~/.config/service-manager/services.yaml`) via `Yams` library
- **Logs:** Redirect stdout/stderr to `~/.config/service-manager/logs/<service>.log`
- **Auto-login:** `SMAppService.mainApp` — macOS 13+ API
- **Build:** Swift Package Manager (no Xcode project needed)
- **macOS target:** 14.0+ (Sonoma) — machine is macOS 26 Tahoe

## Test Plan

### Test Strategy
- **Test type:** Unit tests cho ConfigParser và ProcessManager
- **Coverage target:** 70% (focus vào config parsing + process lifecycle)
- **Test runner:** Swift Testing (built-in Swift 6) + XCTest cho legacy compatibility

### Test Cases (outline)
| # | Component | Scenario | Expected | Priority |
|---|-----------|----------|----------|----------|
| 1 | ConfigParser | Parse valid YAML with 3 services | 3 ServiceConfig objects | P0 |
| 2 | ConfigParser | Parse YAML missing optional fields | Default values applied | P0 |
| 3 | ConfigParser | Parse malformed YAML | Error thrown, no crash | P0 |
| 4 | ConfigParser | Save config back to YAML | File round-trips correctly | P1 |
| 5 | ProcessManager | Start a simple command (`echo hello`) | Process runs, stdout captured | P0 |
| 6 | ProcessManager | Stop a running process | Process terminated, status updated | P0 |
| 7 | ProcessManager | Start process with working_dir | Process runs in correct directory | P1 |
| 8 | ProcessManager | Process exits with error | Status = failed, exit code logged | P1 |

### Mock Dependencies
- ConfigParser: dùng temporary directory thay vì `~/.config/`
- ProcessManager: test với process thật đơn giản (`/bin/echo`, `/bin/sleep`) — không cần mock

### Test Data
- Fixture YAML strings (inline trong test code)
- Temporary test directory cho file I/O

### Prerequisites
- Thêm test target trong Package.swift
- Không cần conftest — Swift Testing không có fixture pattern, dùng setup/teardown methods

---

## Phase 0 — Project Scaffolding

**File:** `phase-00-scaffold.md`

Tạo Swift Package, cấu trúc app bundle, build được `.app` chạy được.

### Files created/modified
| File | Action | Description |
|------|--------|-------------|
| `Package.swift` | Create | SPM manifest, product = macOS application, dependency = Yams |
| `Sources/ServiceManager/App.swift` | Create | `@main` entry point, `MenuBarExtra` shell |
| `Tests/ServiceManagerTests/ConfigParserTests.swift` | Create | Empty test file placeholder |
| `Tests/ServiceManagerTests/ProcessManagerTests.swift` | Create | Empty test file placeholder |
| `.gitignore` | Create | Standard Swift + Xcode ignores |

### Verification
```bash
swift build && swift test
open .build/debug/ServiceManager.app  # menubar icon xuất hiện
```

---

## Phase 1 — Config Parser (Test → Review → Impl)

### Phase 1a — Test: ConfigParser

**File:** `phase-01a-test-config-parser.md`

Viết unit tests cho ConfigParser — parse YAML thành `[ServiceConfig]`, save ngược lại.

**Test cases:** P0 #1, #2, #3, #4 từ Test Plan

**Files:**
| File | Action |
|------|--------|
| `Tests/ServiceManagerTests/ConfigParserTests.swift` | Write tests |

**Verification:** `swift test --filter ConfigParserTests` → 4 tests FAIL (chưa có impl)

### Phase 1b — Test Review Gate

**File:** `phase-01b-test-review.md`

User review tests trước khi implement. Confirm:
- Test cases đủ coverage cho config parsing?
- Edge cases (file không tồn tại, permission denied) đã cover?

### Phase 1c — Impl: ConfigParser

**File:** `phase-01c-impl-config-parser.md`

Implement ConfigParser để pass tất cả tests.

**Files:**
| File | Action | Description |
|------|--------|-------------|
| `Sources/ServiceManager/Models/ServiceConfig.swift` | Create | Struct: `name`, `command`, `workingDir`, `autoStart`, `shellWrapped` |
| `Sources/ServiceManager/Config/ConfigParser.swift` | Create | Load/save YAML config, default path `~/.config/service-manager/services.yaml` |

**Verification:** `swift test --filter ConfigParserTests` → tất cả PASS

---

## Phase 2 — Process Manager (Test → Review → Impl)

### Phase 2a — Test: ProcessManager

**File:** `phase-02a-test-process-manager.md`

Viết unit tests cho ProcessManager — spawn, stop, monitor processes.

**Test cases:** P0 #5, #6, #7, #8 từ Test Plan

**Files:**
| File | Action |
|------|--------|
| `Tests/ServiceManagerTests/ProcessManagerTests.swift` | Write tests |

**Verification:** `swift test --filter ProcessManagerTests` → tests FAIL

### Phase 2b — Test Review Gate

**File:** `phase-02b-test-review.md`

User review tests. Confirm:
- Process lifecycle test đủ? (start → running → stop → terminated)
- Timeout test cho graceful shutdown?

### Phase 2c — Impl: ProcessManager

**File:** `phase-02c-impl-process-manager.md`

Implement ProcessManager để pass tests.

**Files:**
| File | Action | Description |
|------|--------|-------------|
| `Sources/ServiceManager/Process/ProcessManager.swift` | Create | Singleton quản lý child processes: start, stop, monitor |
| `Sources/ServiceManager/Process/ProcessMonitor.swift` | Create | Async stream theo dõi process exit, redirect output ra log file |
| `Sources/ServiceManager/Models/ProcessStatus.swift` | Create | Enum: `stopped`, `starting`, `running`, `stopping`, `failed(exitCode: Int)` |

**Key design decisions:**
- `ProcessManager` conform `ProcessManagerProtocol` — cho DI trong AppState tests
- Shell wrapper: `/bin/zsh -lc "<command>"` để load PATH và shell environment
- Stop sequence: SIGTERM → wait 3s → SIGKILL nếu vẫn running
- Log redirect: stdout/stderr → `~/.config/service-manager/logs/<service-name>.log`
- Mỗi service = 1 `Process` instance, track bằng ID (service name)

**Verification:** `swift test --filter ProcessManagerTests` → tất cả PASS

---

## Phase 3 — App State & MenuBar UI (Test → Review → Impl)

### Phase 3a — Test: AppState

**File:** `phase-03a-test-app-state.md`

Test AppState — observable object quản lý service list + status mapping.

**Files:**
| File | Action |
|------|--------|
| `Tests/ServiceManagerTests/AppStateTests.swift` | Create + write tests |

**DI Strategy:** AppState nhận `ProcessManagerProtocol` qua initializer — test inject mock, production inject real `ProcessManager`.

```swift
protocol ProcessManagerProtocol: ObservableObject {
    func start(service: ServiceConfig) async throws
    func stop(serviceId: String) async
    func status(serviceId: String) -> ProcessStatus
}
```

Mock: `MockProcessManager` với `startCalled`, `stopCalled` counters để verify behavior.

**Test cases:**
- Load config → services populated
- Start service → status changes to `.running`
- Stop service → status changes to `.stopped`
- Config reload → new services appear, running services preserved

### Phase 3b — Test Review Gate

**File:** `phase-03b-test-review.md`

### Phase 3c — Impl: AppState + MenuBar UI

**File:** `phase-03c-impl-menubar-ui.md`

Kết nối AppState với MenuBarExtra UI.

**Files:**
| File | Action | Description |
|------|--------|-------------|
| `Sources/ServiceManager/AppState.swift` | Create | `@Observable` class: services, status map, start/stop actions |
| `Sources/ServiceManager/App.swift` | Update | Full MenuBarExtra implementation với dynamic menu |
| `Sources/ServiceManager/Views/ServiceMenuItem.swift` | Create | View cho từng service: name + status dot + Start/Stop/Restart |
| `Sources/ServiceManager/Views/StatusBarIcon.swift` | Create | SF Symbol icon cho menubar (gear icon default) |

**Menu structure:**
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

**Note:** `MenuBarExtra` không support inline buttons — mỗi service action là nested menu item trong submenu của service đó.

**Verification:** App build được, menubar icon xuất hiện, click → menu hiện đúng service + status

---

## Phase 4 — Settings Window (Test → Review → Impl)

### Phase 4a — Test: Settings ViewModel

**File:** `phase-04a-test-settings.md`

Test SettingsViewModel — CRUD operations trên service list.

**Files:**
| File | Action |
|------|--------|
| `Tests/ServiceManagerTests/SettingsViewModelTests.swift` | Create + write tests |

### Phase 4b — Test Review Gate

**File:** `phase-04b-test-review.md`

### Phase 4c — Impl: Settings Window

**File:** `phase-04c-impl-settings-window.md`

Cửa sổ settings để add/edit/delete services.

**Files:**
| File | Action | Description |
|------|--------|-------------|
| `Sources/ServiceManager/Settings/SettingsViewModel.swift` | Create | ViewModel: add, edit, delete, reorder services |
| `Sources/ServiceManager/Settings/SettingsView.swift` | Create | SwiftUI window: form nhập name/command/workingDir/autoStart |
| `Sources/ServiceManager/Settings/ServiceFormView.swift` | Create | Form cho 1 service: text fields + toggle |

**Verification:** Mở settings → add service mới → save → menu xuất hiện service mới

---

## Phase 5 — Login Item + Polish

**File:** `phase-05-login-item-polish.md`

Không cần test phase — phụ thuộc system API khó test.

**Files:**
| File | Action | Description |
|------|--------|-------------|
| `Sources/ServiceManager/LoginItem/LoginItemManager.swift` | Create | `SMAppService.mainApp` wrapper: enable/disable login item |
| `Sources/ServiceManager/Config/ConfigWatcher.swift` | Create | File monitoring — deferred từ Phase 1 |
| `Sources/ServiceManager/App.swift` | Update | Add "Enable Login Item" toggle + auto-start services |
| `scripts/build-app.sh` | Update | Thêm codesign với entitlements |

**Verification:**
- Toggle login item → check System Settings → Login Items
- App launch → auto-start services chạy tự động
- Edit config file → menu tự động cập nhật

---

## Phase Dependencies

```
Phase 0 (Scaffold)
    ↓
Phase 1 (Config Parser) — test → review → impl
    ↓
Phase 2 (Process Manager) — test → review → impl
    ↓
Phase 3 (AppState + MenuBar) — test → review → impl
    ↓
Phase 4 (Settings Window) — test → review → impl
    ↓
Phase 5 (Login Item + Polish)
```

## Risk Assessment

| Risk | Impact | Mitigation |
|------|--------|------------|
| Swift Package không build được app bundle đúng cấu trúc | Cao | Dùng `scripts/build-app.sh` wrap binary + inject Info.plist |
| `Process` không inherit shell PATH | Cao | Wrap qua `/bin/zsh -lc` |
| `MenuBarExtra` bug trên macOS beta | Trung bình | Fallback sang `NSStatusItem` nếu menu không render đúng |
| Yams dependency version conflict | Thấp | Pin version trong Package.swift |
| App sandbox block process spawn | Đã resolve | Disable sandbox trong entitlements + codesign |

## Estimated Effort

- Phase 0: 30min — scaffold
- Phase 1: 1h — config parser + tests
- Phase 2: 1.5h — process manager + tests
- Phase 3: 1.5h — app state + menubar UI
- Phase 4: 1h — settings window
- Phase 5: 30min — login item + polish
- **Total:** ~6 hours

---

Plan created. To implement:
/be-ship plans/2026-04-26-macos-service-manager/plan.md
