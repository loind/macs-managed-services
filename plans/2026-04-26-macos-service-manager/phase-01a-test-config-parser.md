# Phase 1a: Test — ConfigParser

## Goal
Viết unit tests cho ConfigParser trước khi implement (TDD red phase).

## Test File
`Tests/ServiceManagerTests/ConfigParserTests.swift`

## Test Cases

### Test 1: Parse valid YAML với 3 services
- Input: YAML string với 3 services (CloudCLI, LCP Proxy, GitNexus)
- Assert: Parse thành công, 3 ServiceConfig objects
- Assert: Mỗi service có đúng name, command, autoStart value

### Test 2: Parse YAML thiếu optional fields
- Input: YAML với service chỉ có `name` và `command`
- Assert: `workingDir` = default (`~/`)
- Assert: `autoStart` = false (default)
- Assert: `shellWrapped` = true (default)

### Test 3: Parse malformed YAML
- Input: String không phải valid YAML
- Assert: Throw `ConfigError.invalidFormat`
- Assert: Không crash

### Test 4: Config file không tồn tại
- Input: Path tới file không tồn tại
- Assert: Return empty array (không throw)
- Assert: File không được tạo tự động

### Test 5: Save config round-trip
- Input: Tạo [ServiceConfig], save ra temporary file
- Assert: File tồn tại, valid YAML
- Assert: Load lại từ file → same data

## Dependencies
- Temporary directory cho file I/O tests
- Không cần mock — test với YAML string inline

## Verification
```bash
swift test --filter ConfigParserTests
# Expected: 5 tests FAIL (chưa có implementation)
```
