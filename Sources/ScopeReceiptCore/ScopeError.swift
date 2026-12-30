import Foundation

public enum ScopeError: Error, LocalizedError, Equatable, Sendable {
    case invalid(String)
    case missing(String)
    case unsupportedSchema(Int)

    public var errorDescription: String? {
        switch self {
        case .invalid(let message), .missing(let message): message
        case .unsupportedSchema(let version): "This record uses schema \(version). Keep the data and open it with a compatible ScopeReceipt version."
        }
    }
}
