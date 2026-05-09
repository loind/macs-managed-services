import Foundation

public protocol ProcessManagerProtocol {
    @discardableResult
    func start(service: ServiceConfig) throws -> ServiceProcess
    func stop(service: ServiceConfig)
    func process(for service: ServiceConfig) -> ServiceProcess?
    func isRunning(service: ServiceConfig) -> Bool
}

// Make ProcessManager conform to the protocol
extension ProcessManager: ProcessManagerProtocol {}
