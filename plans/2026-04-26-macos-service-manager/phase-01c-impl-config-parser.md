# Phase 1c: Implementation — ConfigParser

## Goal
Implement ConfigParser để pass tất cả tests từ Phase 1a.

**Blocked by:** Phase 1b (test review approved)

## Files to Create

### 1. `Sources/ServiceManager/Models/ServiceConfig.swift`
```swift
struct ServiceConfig: Codable, Equatable, Identifiable {
    let id: String        // derived from name (slugified)
    var name: String
    var command: String
    var workingDir: String     // default: "~/"
    var autoStart: Bool        // default: false
    var shellWrapped: Bool     // default: true — wrap in /bin/zsh -lc
}
```

### 2. `Sources/ServiceManager/Config/ConfigParser.swift`
- `load(from: URL) throws -> [ServiceConfig]`
- `save(_ services: [ServiceConfig], to: URL) throws`
- Default config path: `~/.config/service-manager/services.yaml`
- Sử dụng `Yams` để encode/decode YAML
- Handle: file không tồn tại → return empty, malformed → throw error

## Implementation Notes
- Shell wrapper logic: nếu `shellWrapped = true`, command chạy qua `/bin/zsh -lc "<command>"`
- `id` field: slugify từ `name` (lowercase, replace spaces với dash, remove special chars)
- Config file format matching brainstorm spec

## Verification
```bash
swift test --filter ConfigParserTests
# Expected: All tests PASS
swift build
# Expected: No compile errors
```
