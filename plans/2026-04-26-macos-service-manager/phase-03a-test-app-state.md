# Phase 3a: Test — AppState

## Goal
Viết unit tests cho AppState — observable object quản lý service list + status.

## Test File
`Tests/ServiceManagerTests/AppStateTests.swift`

## Test Cases

### Test 1: Load config → services populated
- Mock ConfigParser trả về 3 services
- Assert: AppState.services count = 3
- Assert: Tất cả services status = `.stopped`

### Test 2: Start service → status changes
- Start service
- Assert: Status = `.running`

### Test 3: Stop service → status changes
- Start service, sau đó stop
- Assert: Status = `.stopped`

### Test 4: Config reload → new services appear
- Reload config với service mới
- Assert: New service trong list
- Assert: Running services không bị restart

### Test 5: Auto-start services on launch
- Config có 2 services với autoStart = true
- Call `initialize()` 
- Assert: 2 services auto-started, status = `.running`

## Verification
```bash
swift test --filter AppStateTests
# Expected: Tests FAIL
```
