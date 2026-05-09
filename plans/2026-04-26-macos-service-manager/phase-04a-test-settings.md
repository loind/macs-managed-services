# Phase 4a: Test — Settings ViewModel

## Goal
Test SettingsViewModel — CRUD operations trên service list.

## Test File
`Tests/ServiceManagerTests/SettingsViewModelTests.swift`

## Test Cases
- Add service → list count increases
- Edit service → changes persisted
- Delete service → list count decreases
- Validate: name không được trùng, command không được rỗng

## Verification
```bash
swift test --filter SettingsViewModelTests
```
