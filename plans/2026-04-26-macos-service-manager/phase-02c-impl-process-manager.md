# Phase 2c: Implementation — ProcessManager

## Goal
Implement ProcessManager để pass tất cả tests từ Phase 2a.

**Blocked by:** Phase 2b (test review approved)

## Files to Create

### 1. `Sources/ServiceManager/Models/ProcessStatus.swift`
```swift
enum ProcessStatus: Equatable {
    case stopped
    case starting
    case running
    case stopping
    case failed(exitCode: Int32)
}
```

### 2. `Sources/ServiceManager/Process/ProcessManager.swift`
Protocol + implementation:
```swift
protocol ProcessManagerProtocol: ObservableObject {
    func start(service: ServiceConfig) async throws
    func stop(serviceId: String) async
    func status(serviceId: String) -> ProcessStatus
    func isRunning(serviceId: String) -> Bool
}

class ProcessManager: ProcessManagerProtocol { ... }
```

Singleton quản lý child processes:
- `start(service: ServiceConfig) async throws -> Void`
- `stop(serviceId: String) async -> Void`
- `status(serviceId: String) -> ProcessStatus`
- `isRunning(serviceId: String) -> Bool`

**Key design:**
- Shell wrapper: `/bin/zsh -lc "<command>"` khi `service.shellWrapped = true`
- Stop sequence: `process.interrupt()` (SIGTERM) → wait 3s → `process.terminate()` (SIGKILL)
- Track processes by service ID trong dictionary
- Double start protection: check existing trước khi tạo mới

### 3. `Sources/ServiceManager/Process/ProcessMonitor.swift`
- Theo dõi process lifecycle qua `Process` termination handler
- Redirect stdout/stderr → log file: `~/.config/service-manager/logs/<service-name>.log`
- `FileHandle` với `readabilityHandler` cho async output capture
- Update `ProcessStatus` trong AppState khi process thay đổi

## Implementation Notes
- Log file: create directory nếu chưa tồn tại, append mode
- PATH resolution: shell wrapper tự động resolve PATH từ environment
- Working directory: `URL(fileURLWithPath: service.workingDir)` → `process.currentDirectoryURL`
- Async/await pattern cho start/stop — không block main thread

## Verification
```bash
swift test --filter ProcessManagerTests
# Expected: All tests PASS
swift build
# Expected: No compile errors
```
