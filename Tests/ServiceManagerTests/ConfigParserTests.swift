import Foundation
import ServiceManagerCore

struct ConfigParserTests {
    static func allTests() -> [(String, () throws -> Void)] {
        [
            ("test_parseValidYAML_returnsThreeServices", test_parseValidYAML_returnsThreeServices),
            ("test_parseYAML_missingOptionalFields_usesDefaults", test_parseYAML_missingOptionalFields_usesDefaults),
            ("test_parseMalformedYAML_throwsInvalidFormat", test_parseMalformedYAML_throwsInvalidFormat),
            ("test_loadFromFile_notExists_returnsEmptyArray", test_loadFromFile_notExists_returnsEmptyArray),
            ("test_saveAndLoad_roundTrip_preservesData", test_saveAndLoad_roundTrip_preservesData),
            ("test_parseYAML_duplicateServiceNames_throwsDuplicateName", test_parseYAML_duplicateServiceNames_throwsDuplicateName),
            ("test_loadFromFile_permissionDenied_throwsPermissionError", test_loadFromFile_permissionDenied_throwsPermissionError),
            ("test_parseYAML_emptyFile_returnsEmptyArray", test_parseYAML_emptyFile_returnsEmptyArray),
            ("test_parseYAML_emptyCommandString_throwsValidationError", test_parseYAML_emptyCommandString_throwsValidationError),
        ]
    }

    static func test_parseValidYAML_returnsThreeServices() throws {
        
        let yaml = """
        services:
          - name: CloudCLI
            command: cloudcli
            auto_start: true
          - name: LCP Proxy
            command: node /opt/homebrew/bin/lcp --proxyUrl https://example.com --port 8010
            auto_start: true
          - name: GitNexus
            command: gitnexus serve
            working_dir: ~/projects/gitnexus
            auto_start: false
        """

        let parser = ConfigParser()
        let services = try parser.parse(yaml: yaml)

        assertEqual(services.count, 3, "Expected 3 services")

        let cloudCLI = services[0]
        assertEqual(cloudCLI.name, "CloudCLI")
        assertEqual(cloudCLI.command, "cloudcli")
        assertTrue(cloudCLI.autoStart)

        let lcp = services[1]
        assertEqual(lcp.name, "LCP Proxy")
        assertTrue(lcp.command.contains("lcp"))
        assertTrue(lcp.autoStart)

        let gitnexus = services[2]
        assertEqual(gitnexus.name, "GitNexus")
        assertEqual(gitnexus.command, "gitnexus serve")
        assertFalse(gitnexus.autoStart)
    }

    static func test_parseYAML_missingOptionalFields_usesDefaults() throws {
        
        let yaml = """
        services:
          - name: MinimalService
            command: echo hello
        """

        let parser = ConfigParser()
        let services = try parser.parse(yaml: yaml)

        assertEqual(services.count, 1)
        let svc = services[0]
        assertEqual(svc.name, "MinimalService")
        assertEqual(svc.command, "echo hello")
        assertEqual(svc.workingDir, "~/", "Default workingDir should be ~/")
        assertFalse(svc.autoStart, "Default autoStart should be false")
        assertTrue(svc.shellWrapped, "Default shellWrapped should be true")
    }

    static func test_parseMalformedYAML_throwsInvalidFormat() throws {
        
        let yaml = "{{{ not valid yaml at all [[[:::]]]"

        let parser = ConfigParser()
        var threw = false
        do {
            _ = try parser.parse(yaml: yaml)
        } catch ConfigError.invalidFormat {
            threw = true
        } catch {
            fatalError("Expected ConfigError.invalidFormat but got \(error)")
        }
        assertTrue(threw, "Expected ConfigError.invalidFormat for malformed YAML")
    }

    static func test_loadFromFile_notExists_returnsEmptyArray() throws {
        
        let tempDir = FileManager.default.temporaryDirectory
        let fakePath = tempDir.appendingPathComponent("nonexistent-\(UUID().uuidString).yaml")

        let parser = ConfigParser()
        let services = try parser.load(from: fakePath)

        assertEqual(services.count, 0, "Expected empty array for non-existent file")
        assertFalse(FileManager.default.fileExists(atPath: fakePath.path), "File should not be created")
    }

    static func test_saveAndLoad_roundTrip_preservesData() throws {
        
        let services: [ServiceConfig] = [
            ServiceConfig(name: "TestService", command: "echo test", workingDir: "/tmp", autoStart: true, shellWrapped: false),
            ServiceConfig(name: "AnotherService", command: "sleep 10", workingDir: "~/", autoStart: false, shellWrapped: true),
        ]

        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("test-config-\(UUID().uuidString).yaml")

        let parser = ConfigParser()
        try parser.save(services, to: testFile)

        assertTrue(FileManager.default.fileExists(atPath: testFile.path), "Config file should exist")

        let loaded = try parser.load(from: testFile)
        assertEqual(loaded.count, 2, "Expected 2 services after round-trip")
        assertEqual(loaded[0].name, "TestService")
        assertTrue(loaded[0].autoStart)
        assertFalse(loaded[0].shellWrapped)
        assertEqual(loaded[1].name, "AnotherService")
        assertFalse(loaded[1].autoStart)

        try? FileManager.default.removeItem(at: testFile)
    }

    static func test_parseYAML_duplicateServiceNames_throwsDuplicateName() throws {
        
        let yaml = """
        services:
          - name: MyService
            command: echo one
          - name: MyService
            command: echo two
        """

        let parser = ConfigParser()
        var threw = false
        do {
            _ = try parser.parse(yaml: yaml)
        } catch ConfigError.duplicateName {
            threw = true
        } catch {
            fatalError("Expected ConfigError.duplicateName but got \(error)")
        }
        assertTrue(threw, "Expected ConfigError.duplicateName for duplicate service names")
    }

    static func test_loadFromFile_permissionDenied_throwsPermissionError() throws {
        
        let tempDir = FileManager.default.temporaryDirectory
        let testFile = tempDir.appendingPathComponent("readonly-\(UUID().uuidString).yaml")

        FileManager.default.createFile(atPath: testFile.path, contents: "services: []".data(using: .utf8))
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: testFile.path)

        let parser = ConfigParser()
        var threw = false
        do {
            _ = try parser.load(from: testFile)
        } catch ConfigError.permissionDenied {
            threw = true
        } catch {
            threw = true
        }
        assertTrue(threw, "Expected error when reading file without permission")

        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: testFile.path)
        try? FileManager.default.removeItem(at: testFile)
    }

    static func test_parseYAML_emptyFile_returnsEmptyArray() throws {
        
        let yaml = ""

        let parser = ConfigParser()
        let services = try parser.parse(yaml: yaml)

        assertEqual(services.count, 0, "Expected empty array for empty YAML")
    }

    static func test_parseYAML_emptyCommandString_throwsValidationError() throws {
        
        let yaml = """
        services:
          - name: EmptyCmd
            command: ""
        """

        let parser = ConfigParser()
        var threw = false
        do {
            _ = try parser.parse(yaml: yaml)
        } catch ConfigError.validationFailed {
            threw = true
        } catch {
            fatalError("Expected ConfigError.validationFailed but got \(error)")
        }
        assertTrue(threw, "Expected ConfigError.validationFailed for empty command")
    }
}
