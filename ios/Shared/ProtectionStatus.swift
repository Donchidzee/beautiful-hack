import Foundation

/// What the protection decided: a seller on the Ministry of Health's list is OK, any other is illegal.
nonisolated enum ProtectionStatus: String, Hashable, Sendable {
    case authorised
    case illegal

    /// One word, for labels.
    var shortTitle: String {
        switch self {
        case .authorised: "OK"
        case .illegal: "Illegal"
        }
    }

    var symbolName: String {
        switch self {
        case .authorised: "checkmark.seal.fill"
        case .illegal: "xmark.octagon.fill"
        }
    }

    var isWarning: Bool {
        self == .illegal
    }
}
