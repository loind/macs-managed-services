import Foundation
import ServiceManagerCore

struct ProcessManagerTests {
    static func allTests() -> [(String, () throws -> Void)] {
        [
            ("test_startSimpleCommand_capturesStdout", test_startSimpleCommand_capturesStdout),
            ("test_startLongRunningProcess_canStop", test_startLongRunningProcess_canStop),
            ("test_startProcessWithWorkingDir_usesCorrectDirectory", test_startProcessWithWorkingDir_usesCorrectDirectory),
            ("test_processExitWithNonZeroCode_reportsFailed", test_processExitWithNonZeroCode_reportsFailed),
            ("test_doubleStart_returnsExistingProcess", test_doubleStart_returnsExistingProcess),
            ("test_stopNonRunningProcess_noCrash", test_stopNonRunningProcess_noCrash),
        ]
    }

    // Test 1: Start simple command, capture stdout
    static func test_startSimpleCommand_capturesStdout() throws {
        
        let manager = ProcessManager()
        let service = ServiceConfig(name: "Echo", command: "/bin/echo hello")

        let process = try manager.start(service: service)
        assertTrue(process.status == .running, "Process should be running initially")

        // Wait for process to complete
        Thread.sleep(forTimeInterval: 1)

        let updated = manager.process(for: service)
        assertTrue(updated?.status == .stopped, "Process should be stopped after exit")
        assertEqual(updated?.stdout?.trimmingCharacters(in: .whitespacesAndNewlines), "hello", "Should capture stdout")
    }

    // Test 2: Start long-running process, then stop it
    static func test_startLongRunningProcess_canStop() throws {
        
        let manager = ProcessManager()
        let service = ServiceConfig(name: "Sleep", command: "/bin/sleep 10")

        let process = try manager.start(service: service)
        assertTrue(process.status == .running, "Process should be running")
        assertTrue(process.pid > 0, "Process should have a valid PID")

        // Stop the process
        manager.stop(service: service)

        Thread.sleep(forTimeInterval: 2)

        let updated = manager.process(for: service)
        let stoppedOrStopping = updated?.status == .stopped || updated?.status == .stopping
        assertTrue(stoppedOrStopping, "Process should be stopped or stopping after stop()")
    }

    // Test 3: Process runs in correct working directory
    static func test_startProcessWithWorkingDir_usesCorrectDirectory() throws {
        
        let manager = ProcessManager()
        let expectedDir = (FileManager.default.temporaryDirectory.path as NSString).standardizingPath
        let service = ServiceConfig(
            name: "Pwd",
            command: "/bin/pwd",
            workingDir: expectedDir,
            shellWrapped: false
        )

        _ = try manager.start(service: service)

        // Wait for process to complete (poll up to 3s)
        var waited: TimeInterval = 0
        while waited < 3 {
            if let p = manager.process(for: service), p.status != .running { break }
            Thread.sleep(forTimeInterval: 0.1)
            waited += 0.1
        }

        let updated = manager.process(for: service)
        let actualPath = (updated?.stdout?.trimmingCharacters(in: .whitespacesAndNewlines) as NSString?)?.standardizingPath ?? ""
        assertEqual(actualPath, expectedDir, "Process should run in workingDir")
    }

    // Test 4: Process exits with non-zero code → .failed
    static func test_processExitWithNonZeroCode_reportsFailed() throws {
        
        let manager = ProcessManager()
        // /usr/bin/false always exits with code 1
        let service = ServiceConfig(name: "Fail", command: "/usr/bin/false")

        _ = try manager.start(service: service)

        var waited: TimeInterval = 0
        while waited < 3 {
            if let p = manager.process(for: service), p.status != .running { break }
            Thread.sleep(forTimeInterval: 0.1)
            waited += 0.1
        }

        let updated = manager.process(for: service)
        if case .failed(let code) = updated?.status {
            assertEqual(code, 1, "Exit code should be 1")
        } else {
            fail("Expected .failed status, got \(String(describing: updated?.status))")
        }
    }

    // Test 5: Double start returns existing process
    static func test_doubleStart_returnsExistingProcess() throws {
        
        let manager = ProcessManager()
        let service = ServiceConfig(name: "Sleep2", command: "/bin/sleep 5")

        let first = try manager.start(service: service)
        let second = try manager.start(service: service)

        assertEqual(first.pid, second.pid, "Double start should return same process")

        // Cleanup
        manager.stop(service: service)
    }

    // Test 6: Stop non-running process → no crash
    static func test_stopNonRunningProcess_noCrash() throws {
        
        let manager = ProcessManager()
        let service = ServiceConfig(name: "NeverStarted", command: "/bin/echo test")

        // Stop without start — should be a no-op
        manager.stop(service: service)

        // No assertion needed — if we got here, it didn't crash
        assertTrue(true, "Stopping non-running process should not crash")
    }
}
