import Foundation
import ServiceManagerCore

struct AppStateTests {
    static func allTests() -> [(String, () throws -> Void)] {
        [
            ("test_loadConfig_populatesServices", test_loadConfig_populatesServices),
            ("test_startService_changesStatus", test_startService_changesStatus),
            ("test_stopService_changesStatus", test_stopService_changesStatus),
            ("test_reloadConfig_newServicesAppear", test_reloadConfig_newServicesAppear),
            ("test_autoStartServices_onLaunch", test_autoStartServices_onLaunch),
        ]
    }

    // Test 1: Load config → services populated, all stopped
    static func test_loadConfig_populatesServices() throws {
        
        let configParser = MockConfigParser()
        configParser.servicesToReturn = [
            ServiceConfig(name: "Service A", command: "/bin/echo a", autoStart: false),
            ServiceConfig(name: "Service B", command: "/bin/echo b", autoStart: false),
            ServiceConfig(name: "Service C", command: "/bin/echo c", autoStart: true),
        ]
        let processManager = MockProcessManager()
        let appState = AppState(configParser: configParser, processManager: processManager)

        try appState.loadConfig()

        assertEqual(appState.services.count, 3, "Should have 3 services")
        for svc in appState.services {
            let status = appState.status(for: svc)
            assertTrue(status == .stopped, "Service '\(svc.name)' should be stopped after load")
        }
    }

    // Test 2: Start service → status changes to .running
    static func test_startService_changesStatus() throws {
        
        let configParser = MockConfigParser()
        configParser.servicesToReturn = [
            ServiceConfig(name: "Echo", command: "/bin/echo hello", autoStart: false),
        ]
        let processManager = MockProcessManager()
        let appState = AppState(configParser: configParser, processManager: processManager)

        try appState.loadConfig()
        try appState.startService(appState.services[0])

        let status = appState.status(for: appState.services[0])
        assertTrue(status == .running, "Service should be running after start")
    }

    // Test 3: Start then stop → status changes to .stopped
    static func test_stopService_changesStatus() throws {
        
        let configParser = MockConfigParser()
        configParser.servicesToReturn = [
            ServiceConfig(name: "Sleep", command: "/bin/sleep 1", autoStart: false),
        ]
        let processManager = MockProcessManager()
        let appState = AppState(configParser: configParser, processManager: processManager)

        try appState.loadConfig()
        try appState.startService(appState.services[0])
        appState.stopService(appState.services[0])

        let status = appState.status(for: appState.services[0])
        assertTrue(status == .stopped, "Service should be stopped after stop")
    }

    // Test 4: Reload config → new services appear
    static func test_reloadConfig_newServicesAppear() throws {
        
        let configParser = MockConfigParser()
        configParser.servicesToReturn = [
            ServiceConfig(name: "Service A", command: "/bin/echo a", autoStart: false),
        ]
        let processManager = MockProcessManager()
        let appState = AppState(configParser: configParser, processManager: processManager)

        try appState.loadConfig()
        assertEqual(appState.services.count, 1, "Should have 1 service initially")

        // Change config to have 2 services
        configParser.servicesToReturn = [
            ServiceConfig(name: "Service A", command: "/bin/echo a", autoStart: false),
            ServiceConfig(name: "Service B", command: "/bin/echo b", autoStart: false),
        ]
        try appState.loadConfig()

        assertEqual(appState.services.count, 2, "Should have 2 services after reload")
        let names = appState.services.map { $0.name }
        assertTrue(names.contains("Service B"), "New service should appear after reload")
    }

    // Test 5: Auto-start services on initialize
    static func test_autoStartServices_onLaunch() throws {
        
        let configParser = MockConfigParser()
        configParser.servicesToReturn = [
            ServiceConfig(name: "AutoStart", command: "/bin/sleep 1", autoStart: true),
            ServiceConfig(name: "Manual", command: "/bin/echo x", autoStart: false),
        ]
        let processManager = MockProcessManager()
        let appState = AppState(configParser: configParser, processManager: processManager)

        try appState.initialize()

        let autoStartSvc = appState.services.first { $0.name == "AutoStart" }!
        let manualSvc = appState.services.first { $0.name == "Manual" }!
        assertTrue(appState.status(for: autoStartSvc) == .running, "autoStart service should be running")
        assertTrue(appState.status(for: manualSvc) == .stopped, "non-autoStart service should be stopped")
    }
}

// MARK: - Mocks

class MockConfigParser: ConfigParserProtocol {
    var servicesToReturn: [ServiceConfig] = []
    var savedServices: [ServiceConfig]?
    var useSavedServices: Bool = false

    func parse(yaml: String) throws -> [ServiceConfig] { servicesToReturn }
    func load(from url: URL? = nil) throws -> [ServiceConfig] {
        if useSavedServices, let saved = savedServices { return saved }
        return servicesToReturn
    }
    func save(_ services: [ServiceConfig], to url: URL? = nil) throws { savedServices = services }
}

class MockProcessManager: ProcessManagerProtocol {
    private var processes: [String: MockServiceProcess] = [:]

    @discardableResult
    func start(service: ServiceConfig) throws -> ServiceProcess {
        let proc = MockServiceProcess(service: service, status: .running)
        processes[service.id] = proc
        return proc
    }

    func stop(service: ServiceConfig) {
        processes[service.id]?.status = .stopped
    }

    func process(for service: ServiceConfig) -> ServiceProcess? {
        processes[service.id]
    }

    func isRunning(service: ServiceConfig) -> Bool {
        processes[service.id]?.status == .running
    }
}

class MockServiceProcess: ServiceProcess {
    init(service: ServiceConfig, status: ProcessStatus = .stopped) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/echo")
        super.init(service: service, process: p, status: status)
    }
}
