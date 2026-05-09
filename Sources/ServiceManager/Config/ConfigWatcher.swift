import Foundation

/// Watches the config file for changes and triggers a reload callback.
/// Debounces 500ms to avoid firing on every keystroke.
class ConfigWatcher {
    private var source: DispatchSourceFileSystemObject?
    private var debounceWorkItem: DispatchWorkItem?
    private let onChange: @MainActor () -> Void

    init(configURL: URL, onChange: @escaping @MainActor () -> Void) {
        self.onChange = onChange
        startWatching(url: configURL)
    }

    deinit {
        source?.cancel()
    }

    private func startWatching(url: URL) {
        let path = url.path
        let fd = open(path, O_EVTONLY)
        guard fd >= 0 else { return }

        let s = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename, .extend, .attrib],
            queue: DispatchQueue.global()
        )
        s.setEventHandler { [weak self] in
            self?.scheduleReload()
        }
        s.setCancelHandler {
            close(fd)
        }
        s.resume()
        source = s
    }

    private func scheduleReload() {
        debounceWorkItem?.cancel()
        let handler = onChange
        let work = DispatchWorkItem {
            DispatchQueue.main.async {
                handler()
            }
        }
        debounceWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }
}
