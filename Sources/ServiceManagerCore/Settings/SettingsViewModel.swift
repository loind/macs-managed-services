import Foundation
import Combine

public enum SettingsViewModelError: Error, LocalizedError {
    case duplicateName(String)
    case emptyCommand

    public var errorDescription: String? {
        switch self {
        case .duplicateName(let name):
            return "Service name '\(name)' already exists"
        case .emptyCommand:
            return "Command cannot be empty"
        }
    }
}

public class SettingsViewModel: ObservableObject {
    @Published public private(set) var services: [ServiceConfig] = []

    private let configParser: ConfigParserProtocol

    public init(configParser: ConfigParserProtocol) {
        self.configParser = configParser
    }

    public func loadConfig() throws {
        services = try configParser.load(from: nil)
    }

    public func addService(_ service: ServiceConfig) throws {
        guard !service.command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw SettingsViewModelError.emptyCommand
        }
        if services.contains(where: { $0.name == service.name }) {
            throw SettingsViewModelError.duplicateName(service.name)
        }
        services.append(service)
        try configParser.save(services, to: nil)
    }

    public func updateService(id: String, name: String, command: String, workingDir: String, autoStart: Bool) throws {
        guard let index = services.firstIndex(where: { $0.id == id }) else { return }
        services[index] = ServiceConfig(
            name: name,
            command: command,
            workingDir: workingDir,
            autoStart: autoStart
        )
        try configParser.save(services, to: nil)
    }

    public func deleteService(id: String) {
        services.removeAll { $0.id == id }
        try? configParser.save(services, to: nil)
    }
}
