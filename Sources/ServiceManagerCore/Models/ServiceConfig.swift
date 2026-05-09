import Foundation

public struct ServiceConfig: Codable, Equatable, Identifiable, Hashable {
    public var id: String { Self.slugify(name) }
    public var name: String
    public var command: String
    public var workingDir: String
    public var autoStart: Bool
    public var shellWrapped: Bool

    public enum CodingKeys: String, CodingKey {
        case name, command
        case workingDir = "working_dir"
        case autoStart = "auto_start"
        case shellWrapped = "shell_wrapped"
    }

    public init(name: String, command: String, workingDir: String = "~/", autoStart: Bool = false, shellWrapped: Bool = true) {
        self.name = name
        self.command = command
        self.workingDir = workingDir
        self.autoStart = autoStart
        self.shellWrapped = shellWrapped
    }

    public static func slugify(_ name: String) -> String {
        name.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-")).inverted)
            .joined()
    }
}

public enum ConfigError: Error, LocalizedError {
    case invalidFormat
    case duplicateName(String)
    case permissionDenied(URL)
    case validationFailed(String)
    case fileNotFound(URL)

    public var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "Invalid YAML format"
        case .duplicateName(let name):
            return "Duplicate service name: \(name)"
        case .permissionDenied(let url):
            return "Permission denied: \(url.path)"
        case .validationFailed(let reason):
            return "Validation failed: \(reason)"
        case .fileNotFound(let url):
            return "Config file not found: \(url.path)"
        }
    }
}
