import Foundation
import Combine

public class AppState: ObservableObject {
    @Published public private(set) var services: [ServiceConfig] = []
    @Published public private(set) var statusMap: [String: ProcessStatus] = [:]

    private let configParser: ConfigParserProtocol
    private let processManager: ProcessManagerProtocol

    public init(configParser: ConfigParserProtocol, processManager: ProcessManagerProtocol) {
        self.configParser = configParser
        self.processManager = processManager
    }

    public func loadConfig(from url: URL? = nil) throws {
        services = try configParser.load(from: url)
        statusMap.removeAll()
        // Sync with actual process state
        for service in services {
            syncProcessStatus(service)
        }
    }

    public func initialize() throws {
        services = try configParser.load(from: nil)
        statusMap.removeAll()
        // Sync status with actual running processes (including external)
        for service in services {
            if let proc = processManager.process(for: service) {
                statusMap[service.id] = proc.status
            } else {
                statusMap[service.id] = .stopped
            }
        }
        // Auto-start services that need it
        for service in services where service.autoStart && statusMap[service.id] != .running {
            try startService(service)
        }
    }

    public func startService(_ service: ServiceConfig) throws {
        _ = try processManager.start(service: service)
        statusMap[service.id] = .running
        objectWillChange.send()
    }

    public func stopService(_ service: ServiceConfig) {
        processManager.stop(service: service)
        statusMap[service.id] = .stopped
        objectWillChange.send()
    }

    public func status(for service: ServiceConfig) -> ProcessStatus {
        statusMap[service.id] ?? .stopped
    }

    public func reloadConfig() throws {
        services = try configParser.load(from: nil)
    }

    /// Sync status from actual process state (called after stop delay)
    public func syncProcessStatus(_ service: ServiceConfig) {
        if let proc = processManager.process(for: service) {
            statusMap[service.id] = proc.status
        } else {
            statusMap[service.id] = .stopped
        }
        objectWillChange.send()
    }
}
