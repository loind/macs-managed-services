import Foundation
import Yams

public class ConfigParser {
    private let defaultConfigURL: URL

    public init(defaultConfigURL: URL? = nil) {
        if let url = defaultConfigURL {
            self.defaultConfigURL = url
        } else {
            let configDir = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent(".config")
                .appendingPathComponent("service-manager")
            self.defaultConfigURL = configDir.appendingPathComponent("services.yaml")
        }
    }

    // Parse YAML string → [ServiceConfig]
    public func parse(yaml: String) throws -> [ServiceConfig] {
        let trimmed = yaml.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return []
        }

        let node: Node
        do {
            guard let n = try Yams.compose(yaml: yaml) else {
                throw ConfigError.invalidFormat
            }
            node = n
        } catch is YamlError {
            throw ConfigError.invalidFormat
        } catch {
            throw ConfigError.invalidFormat
        }

        guard let mapping = node.mapping else {
            throw ConfigError.invalidFormat
        }

        let servicesNode = mapping["services"]
        guard let servicesNode = servicesNode else {
            return []
        }

        guard let sequence = servicesNode.sequence else {
            throw ConfigError.invalidFormat
        }

        var services: [ServiceConfig] = []
        var seenNames: Set<String> = []

        for serviceNode in sequence {
            guard let svcMapping = serviceNode.mapping else {
                throw ConfigError.invalidFormat
            }

            let nameValue = svcMapping["name"]?.string
            guard let nameValue = nameValue, !nameValue.isEmpty else {
                throw ConfigError.validationFailed("Service name is required")
            }

            let cmdValue = svcMapping["command"]?.string
            guard let cmdValue = cmdValue, !cmdValue.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else {
                throw ConfigError.validationFailed("Service '\(nameValue)' has empty command")
            }

            if seenNames.contains(nameValue) {
                throw ConfigError.duplicateName(nameValue)
            }
            seenNames.insert(nameValue)

            let workingDir = svcMapping["working_dir"]?.string ?? "~/"
            let autoStart = svcMapping["auto_start"]?.bool ?? false
            let shellWrapped = svcMapping["shell_wrapped"]?.bool ?? true

            services.append(ServiceConfig(
                name: nameValue,
                command: cmdValue,
                workingDir: workingDir,
                autoStart: autoStart,
                shellWrapped: shellWrapped
            ))
        }

        return services
    }

    // Load config from file URL
    public func load(from url: URL? = nil) throws -> [ServiceConfig] {
        let targetURL = url ?? defaultConfigURL

        guard FileManager.default.fileExists(atPath: targetURL.path) else {
            return []
        }

        let yamlString: String
        do {
            yamlString = try String(contentsOf: targetURL, encoding: .utf8)
        } catch CocoaError.fileReadNoPermission {
            throw ConfigError.permissionDenied(targetURL)
        } catch CocoaError.fileReadNoSuchFile {
            return []
        } catch {
            throw ConfigError.permissionDenied(targetURL)
        }

        return try parse(yaml: yamlString)
    }

    // Save config to file URL
    public func save(_ services: [ServiceConfig], to url: URL? = nil) throws {
        let targetURL = url ?? defaultConfigURL

        let dir = targetURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        var yamlServices: [Node] = []
        for service in services {
            let pairs: [(Node, Node)] = [
                (Node("name"), Node(service.name)),
                (Node("command"), Node(service.command)),
            ]
            var serviceNode = Node(pairs)
            var extraPairs: [(Node, Node)] = []
            if service.workingDir != "~/" {
                extraPairs.append((Node("working_dir"), Node(service.workingDir)))
            }
            if service.autoStart {
                extraPairs.append((Node("auto_start"), (try? Node(true)) ?? Node("true")))
            }
            if !service.shellWrapped {
                extraPairs.append((Node("shell_wrapped"), (try? Node(false)) ?? Node("false")))
            }
            if !extraPairs.isEmpty {
                serviceNode = Node(pairs + extraPairs)
            }
            yamlServices.append(serviceNode)
        }

        let root = Node([
            (Node("services"), Node(yamlServices))
        ])
        let yamlString = try Yams.serialize(node: root)

        try yamlString.write(to: targetURL, atomically: true, encoding: .utf8)
    }
}
