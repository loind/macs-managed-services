# loind-services

Menu-bar app cho macOS quản lý các local service/process — start/stop bằng toggle switch ngay trên menubar, không cần mở terminal hay viết launchd plist.

## Tính năng

- **Menubar panel** kiểu Control Center: mỗi service một row với toggle switch (ON = running, OFF = stopped), icon trạng thái, tên + command rút gọn.
- **Cấu hình bằng YAML** tại `~/.config/service-manager/services.yaml` — auto-reload khi file đổi (FSEvents).
- **Auto-start** services khi app khởi động (per-service `auto_start: true`).
- **Start at login** toggle (SMAppService API, macOS 13+).
- **Settings UI** để add/edit/delete service mà không cần sửa YAML tay.
- **Adaptive icon** yin-yang đổi màu theo Light/Dark mode hệ thống.

## Yêu cầu

- macOS 14 (Sonoma) trở lên
- Apple Silicon (arm64) hoặc Intel
- Swift 6 toolchain (Xcode 16+ hoặc Swift 6.0 standalone) — chỉ cần khi build từ source

## Cài đặt

### Từ DMG (recommended)

```bash
./scripts/build-dmg.sh
open .build/dmg/loind-services.dmg
```

Mount → kéo `loind-services.app` vào `Applications`.

Lần đầu mở từ `/Applications` Gatekeeper sẽ chặn (ad-hoc sign):

```bash
xattr -dr com.apple.quarantine /Applications/loind-services.app
```

Hoặc chuột phải app → Open → Open trong dialog cảnh báo.

### Từ source (debug)

```bash
swift build
./scripts/build-app.sh
open .build/arm64-apple-macosx/debug/ServiceManager.app
```

## Cấu hình service

File: `~/.config/service-manager/services.yaml`

```yaml
services:
  - name: My API
    command: uvicorn app.main:app --reload --port 8000
    working_dir: ~/code/my-api
    auto_start: true
    shell_wrapped: true

  - name: Redis
    command: redis-server
    working_dir: ~/
    auto_start: false
    shell_wrapped: false
```

| Field | Bắt buộc | Mô tả |
|-------|----------|-------|
| `name` | ✓ | Tên hiển thị trên menubar (unique) |
| `command` | ✓ | Lệnh shell để chạy |
| `working_dir` | | Thư mục làm việc, default `~/` |
| `auto_start` | | Tự chạy khi app khởi động, default `false` |
| `shell_wrapped` | | Bọc command qua `/bin/zsh -c`, default `true`. Đặt `false` nếu command là binary trực tiếp |

App auto-reload khi file YAML thay đổi — không cần restart.

## Kiến trúc

```
Sources/
├── ServiceManager/         # macOS app (executable target)
│   ├── App.swift           # @main, MenuBarExtra scene
│   ├── Views/              # SwiftUI views (menubar panel, icon)
│   ├── Settings/           # Settings window UI
│   ├── Config/             # FSEvents config watcher
│   ├── LoginItem/          # SMAppService start-at-login
│   └── Resources/          # AppIcon.icns, menubar PNGs
└── ServiceManagerCore/     # Pure Swift logic (testable)
    ├── AppState.swift      # Service state + actions
    ├── Models/             # ServiceConfig, ProcessStatus
    ├── Process/            # ProcessManager (Foundation Process)
    ├── Config/             # YAML parser (Yams)
    └── Settings/           # SettingsViewModel
```

Tách executable / core library để test logic không cần bật UI. Test target: `Tests/ServiceManagerTests/`.

## Scripts

| Script | Mô tả |
|--------|-------|
| `scripts/build-app.sh` | Build debug, đóng gói `.app` bundle để chạy local |
| `scripts/build-dmg.sh` | Build release, đóng gói `.app` + tạo `loind-services.dmg` để phân phối |
| `scripts/gen-icon.swift` | Generate `AppIcon.icns` đa độ phân giải (16 → 1024) |
| `scripts/install-icon.sh` | Cài icon vào assets |

## Phát triển

```bash
swift build              # build debug
swift test               # chạy unit test
swift build -c release   # build release binary
```

Cấu trúc dependencies trong `Package.swift`:

- [Yams](https://github.com/jpsim/Yams) — YAML parsing

## License

Personal project — chưa public license.
