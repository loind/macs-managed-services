# Phase 4c: Implementation — Settings Window

## Goal
Cửa sổ settings để add/edit/delete services.

**Blocked by:** Phase 4b

## Files

### 1. `Sources/ServiceManager/Settings/SettingsViewModel.swift`
- `addService(_ config: ServiceConfig)`
- `updateService(id: String, config: ServiceConfig)`
- `deleteService(id: String)`
- Validate: name unique, command non-empty

### 2. `Sources/ServiceManager/Settings/SettingsView.swift`
- SwiftUI window: List services + Add/Delete buttons
- Open via `Settings` menu item trong `App.swift`

### 3. `Sources/ServiceManager/Settings/ServiceFormView.swift`
- Form: name (text), command (text), workingDir (text), autoStart (toggle)

## Verification
- Mở settings → add service → save → menu có service mới
- Delete service → menu không còn service đó
