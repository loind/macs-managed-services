import Foundation

public protocol ConfigParserProtocol {
    func parse(yaml: String) throws -> [ServiceConfig]
    func load(from url: URL?) throws -> [ServiceConfig]
    func save(_ services: [ServiceConfig], to url: URL?) throws
}

// Make ConfigParser conform to the protocol
extension ConfigParser: ConfigParserProtocol {}
