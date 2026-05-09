import Foundation

// MARK: - Assertion Helpers

nonisolated(unsafe) private var _failures: Int = 0

func assertEqual<T: Equatable>(_ a: T, _ b: T, _ message: String? = nil, file: String = #file, line: Int = #line) {
    if a != b {
        let msg = message ?? "Expected \(a) to equal \(b)"
        fail(msg, file: file, line: line)
    }
}

func assertTrue(_ condition: @autoclosure () -> Bool, _ message: String? = nil, file: String = #file, line: Int = #line) {
    if !condition() {
        let msg = message ?? "Expected true"
        fail(msg, file: file, line: line)
    }
}

func assertFalse(_ condition: @autoclosure () -> Bool, _ message: String? = nil, file: String = #file, line: Int = #line) {
    if condition() {
        let msg = message ?? "Expected false"
        fail(msg, file: file, line: line)
    }
}

func fail(_ message: String, file: String = #file, line: Int = #line) {
    let fileName = (file as NSString).lastPathComponent
    print("  FAIL [\(fileName):\(line)] \(message)")
    _failures += 1
}

func resetFailures() {
    _failures = 0
}

func currentFailures() -> Int {
    _failures
}

// MARK: - Test Runner

@main
struct TestRunner {
    static func main() throws {
        print("Running tests...")
        print()

        var totalTests = 0
        var totalPassed = 0
        var totalFailed = 0

        let suites: [(String, [(String, () throws -> Void)])] = [
            ("ConfigParserTests", ConfigParserTests.allTests()),
            ("ProcessManagerTests", ProcessManagerTests.allTests()),
            ("AppStateTests", AppStateTests.allTests()),
            ("SettingsViewModelTests", SettingsViewModelTests.allTests()),
        ]

        for (suiteName, tests) in suites {
            print("=== \(suiteName) ===")

            for (name, test) in tests {
                totalTests += 1
                resetFailures()
                do {
                    try test()
                    if currentFailures() == 0 {
                        print("  PASS \(name)")
                        totalPassed += 1
                    } else {
                        totalFailed += currentFailures()
                    }
                } catch {
                    print("  ERROR \(name): \(error)")
                    totalFailed += 1
                }
            }

            print()
        }

        print("Results: \(totalPassed)/\(totalTests) passed, \(totalFailed) failed")

        if totalFailed > 0 {
            exit(1)
        }
    }
}
