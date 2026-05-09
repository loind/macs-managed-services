import SwiftUI
import ServiceManagerCore

struct ServiceMenuItem: View {
    let service: ServiceConfig
    @ObservedObject var appState: AppState

    private var isRunning: Bool {
        appState.status(for: service) == .running
    }

    private var statusIcon: String {
        isRunning ? "play.circle.fill" : "stop.circle.fill"
    }

    private var statusColor: Color {
        isRunning ? .green : .secondary
    }

    private var commandSummary: String {
        let trimmed = service.command.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstLine = trimmed.split(separator: "\n").first.map(String.init) ?? trimmed
        return firstLine.count > 48 ? String(firstLine.prefix(48)) + "…" : firstLine
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: statusIcon)
                .font(.system(size: 22))
                .foregroundStyle(statusColor)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(service.name)
                    .font(.system(size: 13, weight: .semibold))
                Text(commandSummary)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: Binding(
                get: { isRunning },
                set: { newValue in
                    if newValue {
                        try? appState.startService(service)
                    } else {
                        appState.stopService(service)
                    }
                }
            ))
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelsHidden()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
