import Foundation

public enum ProcessStatus: Equatable {
    case stopped
    case starting
    case running
    case stopping
    case failed(exitCode: Int32)
}
