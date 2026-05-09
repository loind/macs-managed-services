import Foundation
import ServiceManagerCore

struct SettingsViewModelTests {
    static func allTests() -> [(String, () throws -> Void)] {
        [
            ("test_addService_increasesCount", test_addService_increasesCount),
            ("test_editService_changesPersist", test_editService_changesPersist),
            ("test_deleteService_decreasesCount", test_deleteService_decreasesCount),
            ("test_addDuplicateName_throws", test_addDuplicateName_throws),
            ("test_addEmptyCommand_throws", test_addEmptyCommand_throws),
        ]
    }

    // Test 1: Add service → list count increases
    static func test_addService_increasesCount() throws {
        let parser = MockConfigParser()
        parser.servicesToReturn = []
        let viewModel = SettingsViewModel(configParser: parser)
        try viewModel.loadConfig()

        let newService = ServiceConfig(name: "New Service", command: "/bin/echo hello", autoStart: false)
        try viewModel.addService(newService)

        assertEqual(viewModel.services.count, 1, "Should have 1 service after add")
        assertEqual(viewModel.services[0].name, "New Service", "Service name should match")
    }

    // Test 2: Edit service → changes persisted
    static func test_editService_changesPersist() throws {
        let parser = MockConfigParser()
        parser.servicesToReturn = [
            ServiceConfig(name: "Original", command: "/bin/echo old", autoStart: false),
        ]
        let viewModel = SettingsViewModel(configParser: parser)
        try viewModel.loadConfig()

        try viewModel.updateService(id: "original", name: "Updated", command: "/bin/echo new", workingDir: "/tmp", autoStart: true)

        assertEqual(viewModel.services[0].name, "Updated", "Name should be updated")
        assertEqual(viewModel.services[0].command, "/bin/echo new", "Command should be updated")
        assertTrue(viewModel.services[0].autoStart, "autoStart should be true")
    }

    // Test 3: Delete service → list count decreases
    static func test_deleteService_decreasesCount() throws {
        let parser = MockConfigParser()
        parser.servicesToReturn = [
            ServiceConfig(name: "Service A", command: "/bin/echo a", autoStart: false),
            ServiceConfig(name: "Service B", command: "/bin/echo b", autoStart: false),
        ]
        let viewModel = SettingsViewModel(configParser: parser)
        try viewModel.loadConfig()

        viewModel.deleteService(id: "service-a")

        assertEqual(viewModel.services.count, 1, "Should have 1 service after delete")
        assertEqual(viewModel.services[0].name, "Service B", "Service A should be removed")
    }

    // Test 4: Add duplicate name → throws
    static func test_addDuplicateName_throws() throws {
        let parser = MockConfigParser()
        parser.servicesToReturn = [
            ServiceConfig(name: "Existing", command: "/bin/echo x", autoStart: false),
        ]
        let viewModel = SettingsViewModel(configParser: parser)
        try viewModel.loadConfig()

        var threw = false
        do {
            try viewModel.addService(ServiceConfig(name: "Existing", command: "/bin/echo y", autoStart: false))
        } catch SettingsViewModelError.duplicateName {
            threw = true
        }
        assertTrue(threw, "Adding duplicate name should throw")
    }

    // Test 5: Add empty command → throws
    static func test_addEmptyCommand_throws() throws {
        let parser = MockConfigParser()
        parser.servicesToReturn = []
        let viewModel = SettingsViewModel(configParser: parser)
        try viewModel.loadConfig()

        var threw = false
        do {
            try viewModel.addService(ServiceConfig(name: "NoCommand", command: "", autoStart: false))
        } catch SettingsViewModelError.emptyCommand {
            threw = true
        }
        assertTrue(threw, "Adding service with empty command should throw")
    }
}
