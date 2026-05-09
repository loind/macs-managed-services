import SwiftUI
import AppKit
import ServiceManagerCore

struct MenuPanel: View {
    @ObservedObject var appState: AppState
    @ObservedObject var loginItem: LoginItemManager

    var body: some View {
        VStack(spacing: 0) {
            if appState.services.isEmpty {
                Text("No services configured")
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 2) {
                        ForEach(appState.services) { service in
                            ServiceMenuItem(service: service, appState: appState)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .frame(maxHeight: 360)
            }

            Divider()

            HStack(spacing: 4) {
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("Settings")

                Button {
                    let url = FileManager.default.homeDirectoryForCurrentUser
                        .appendingPathComponent(".config/service-manager/services.yaml")
                    NSWorkspace.shared.open(url)
                } label: {
                    Text("Open Config")
                        .font(.system(size: 12, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    for service in appState.services where appState.status(for: service) == .running {
                        appState.stopService(service)
                    }
                    NSApplication.shared.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.system(size: 14))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .help("Quit")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()

            Toggle(isOn: Binding(
                get: { loginItem.isEnabled },
                set: { _ in loginItem.toggle() }
            )) {
                Text("Start at login")
                    .font(.system(size: 12))
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 320)
    }
}
