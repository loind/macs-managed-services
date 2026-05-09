# Phase 2a: Test — ProcessManager

## Goal
Viết unit tests cho ProcessManager trước khi implement (TDD red phase).

## Test File
`Tests/ServiceManagerTests/ProcessManagerTests.swift`

## Test Cases

### Test 1: Start simple command (`/bin/echo hello`)
- Tạo service với command `/bin/echo hello`
- Start process
- Assert: Process starts successfully
- Assert: stdout captured = "hello\n"
- Assert: Status = `.running` → `.stopped` (sau khi exit)

### Test 2: Start long-running process (`/bin/sleep 10`)
- Tạo service với command `/bin/sleep 10`
- Start process
- Assert: Status = `.running`
- Stop process
- Assert: Status = `.stopped`
- Assert: Process thực sự terminated (không còn trong process list)

### Test 3: Start process với workingDir
- Tạo service với command `pwd` và workingDir = temporary directory
- Start process
- Assert: stdout = path của workingDir

### Test 4: Process exit với error
- Tạo service với command `exit 42` (qua shell)
- Start process
- Assert: Status = `.failed(exitCode: 42)`
- Assert: Exit code logged

### Test 5: Double start protection
- Start process
- Start lại cùng process đó
- Assert: Không tạo process thứ hai — return existing

### Test 6: Stop non-running process
- Stop process chưa start
- Assert: No-op, không crash

## Verification
```bash
swift test --filter ProcessManagerTests
# Expected: Tests FAIL (chưa có implementation)
```
