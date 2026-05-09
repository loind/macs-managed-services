import Foundation

/// Represents a running or recently-run managed process.
open class ServiceProcess: @unchecked Sendable {
    open var status: ProcessStatus = .stopped
    public private(set) var pid: Int32 = 0
    public private(set) var stdout: String?
    public private(set) var stderr: String?
    /// PID of an externally-managed process (not started by this app)
    public var externalPID: Int32?

    let service: ServiceConfig
    private let process: Process
    private let stdoutPipe = Pipe()
    private let stderrPipe = Pipe()
    private var stdoutData = Data()
    private var stderrData = Data()

    public init(service: ServiceConfig, process: Process) {
        self.service = service
        self.process = process
    }

    public init(service: ServiceConfig, process: Process, status: ProcessStatus) {
        self.service = service
        self.process = process
        self.status = status
    }

    /// Create a proxy for an externally-managed process
    public static func externalProxy(service: ServiceConfig, pid: Int32) -> ServiceProcess {
        let dummy = Process()
        dummy.executableURL = URL(fileURLWithPath: "/usr/bin/true")
        let proxy = ServiceProcess(service: service, process: dummy, status: .running)
        proxy.externalPID = pid
        return proxy
    }

    open func start() throws {
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        stdoutPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty {
                self?.stdoutData.append(data)
            }
        }
        stderrPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if !data.isEmpty {
                self?.stderrData.append(data)
            }
        }

        process.terminationHandler = { [weak self] proc in
            let wasIntentionalStop = self?.status == .stopping
            if wasIntentionalStop || proc.terminationStatus == 0 {
                self?.status = .stopped
            } else {
                self?.status = .failed(exitCode: proc.terminationStatus)
            }
            self?.stdout = String(data: self?.stdoutData ?? Data(), encoding: .utf8)
            self?.stderr = String(data: self?.stderrData ?? Data(), encoding: .utf8)
            self?.stdoutPipe.fileHandleForReading.readabilityHandler = nil
            self?.stderrPipe.fileHandleForReading.readabilityHandler = nil
        }

        try process.run()
        pid = process.processIdentifier
        status = .running
    }

    open func stop() {
        // If this is an external process, kill it directly
        if let extPID = externalPID {
            status = .stopping
            kill(extPID, SIGTERM)
            DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                if kill(extPID, 0) == 0 {
                    kill(extPID, SIGKILL)
                }
                self.status = .stopped
            }
            return
        }
        guard process.isRunning else { return }
        status = .stopping
        process.interrupt() // SIGTERM
        // Give it 3 seconds then force kill
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self = self, self.process.isRunning else { return }
            self.process.terminate() // SIGKILL
        }
    }
}

public class ProcessManager {
    private var processes: [String: ServiceProcess] = [:]

    public init() {}

    /// Start a service. Returns existing process if already running (double-start protection).
    @discardableResult
    public func start(service: ServiceConfig) throws -> ServiceProcess {
        // Check if already running internally
        if let existing = processes[service.id], existing.status == .running {
            return existing
        }

        // Check if already running externally — if so, track it but don't start again
        if let pid = findExternalProcessPID(for: service) {
            let proc = ServiceProcess.externalProxy(service: service, pid: pid)
            processes[service.id] = proc
            return proc
        }

        let process = Process()
        process.executableURL = buildExecutableURL(for: service)
        process.arguments = buildArguments(for: service)

        if !service.workingDir.isEmpty {
            let dir = NSString(string: service.workingDir).expandingTildeInPath
            process.currentDirectoryURL = URL(fileURLWithPath: dir)
        }

        let serviceProcess = ServiceProcess(service: service, process: process)
        processes[service.id] = serviceProcess

        try serviceProcess.start()
        return serviceProcess
    }

    public func stop(service: ServiceConfig) {
        guard let proc = processes[service.id] else {
            // Not tracked internally — try external kill
            stopExternalProcess(for: service)
            return
        }
        proc.stop()
    }

    public func process(for service: ServiceConfig) -> ServiceProcess? {
        // Refresh external process status if we don't have an internal one
        if let existing = processes[service.id] {
            // Check if the internal process is still alive
            if existing.status == .running {
                let pid = existing.pid != 0 ? existing.pid : findExternalProcessPID(for: service) ?? 0
                if pid != 0 && kill(pid, 0) != 0 {
                    // Process is gone
                    existing.status = .stopped
                }
            }
            return existing
        }
        // Not tracked — check if running externally
        if let pid = findExternalProcessPID(for: service) {
            let proc = ServiceProcess.externalProxy(service: service, pid: pid)
            processes[service.id] = proc
            return proc
        }
        return nil
    }

    /// Check if a service is running (internal or external)
    public func isRunning(service: ServiceConfig) -> Bool {
        if let proc = processes[service.id], proc.status == .running {
            return true
        }
        return findExternalProcessPID(for: service) != nil
    }

    // MARK: - External Process Detection

    private func findExternalProcessPID(for service: ServiceConfig) -> Int32? {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        task.arguments = ["-f", service.command]
        let pipe = Pipe()
        task.standardOutput = pipe

        do {
            try task.run()
            task.waitUntilExit()
        } catch {
            return nil
        }

        guard let data = try? pipe.fileHandleForReading.readToEnd(),
              let result = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .newlines),
              !result.isEmpty
        else { return nil }

        let pids = result.split(separator: "\n")
        return Int32(pids.first.flatMap { Int($0) } ?? 0)
    }

    private func stopExternalProcess(for service: ServiceConfig) {
        guard let pid = findExternalProcessPID(for: service) else { return }
        kill(pid, SIGTERM)

        // Force kill after 3 seconds if still running
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
            if self.findExternalProcessPID(for: service) != nil {
                kill(pid, SIGKILL)
            }
        }
    }

    // MARK: - Command Parsing

    private func buildExecutableURL(for service: ServiceConfig) -> URL {
        if service.shellWrapped {
            return URL(fileURLWithPath: "/bin/zsh")
        }
        let parts = service.command.split(separator: " ", maxSplits: 1)
        let executable = String(parts[0])
        return URL(fileURLWithPath: executable)
    }

    private func buildArguments(for service: ServiceConfig) -> [String] {
        if service.shellWrapped {
            return ["-lc", service.command]
        }
        let parts = service.command.split(separator: " ", maxSplits: 1)
        if parts.count > 1 {
            return [String(parts[1])]
                .map { $0.split(separator: " ").map(String.init) }
                .flatMap { $0 }
        }
        return []
    }
}
