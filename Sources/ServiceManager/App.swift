import SwiftUI
import ServiceManagerCore
import AppKit


@main
struct ServiceManagerApp: App {
    private let configParser: ConfigParser
    @StateObject private var appState: AppState
    @StateObject private var settingsVM: SettingsViewModel
    @StateObject private var loginItem = LoginItemManager()
    private var configWatcher: ConfigWatcher?

    init() {
        configParser = ConfigParser()
        let configURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/service-manager/services.yaml")
        let processManager = ProcessManager()
        let state = AppState(configParser: configParser, processManager: processManager)
        let settings = SettingsViewModel(configParser: configParser)
        _appState = StateObject(wrappedValue: state)
        _settingsVM = StateObject(wrappedValue: settings)
        try? state.initialize()

        configWatcher = ConfigWatcher(configURL: configURL) { @MainActor [weak state, weak settings] in
            try? state?.loadConfig()
            try? state?.initialize()
            try? settings?.loadConfig()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuPanel(appState: appState, loginItem: loginItem)
        } label: {
            YinYangIcon()
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(viewModel: settingsVM)
                .frame(minWidth: 400, minHeight: 300)
        }
    }
}
