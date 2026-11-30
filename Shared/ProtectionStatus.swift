import Foundation

/// What the protection last saw.
nonisolated enum ProtectionStatus: String, Codable, Hashable, Sendable {
    case watching
    case authorised
    case unverified
    case illegal

    var title: String {
        switch self {
        case .watching: "Protection On"
        case .authorised: "Authorized Seller"
        case .unverified: "Unverified Seller"
        case .illegal: "Illegal Sale in Italy"
        }
    }

    /// One word, for the Dynamic Island.
    var shortTitle: String {
        switch self {
        case .watching: "On"
        case .authorised: "OK"
        case .unverified: "Caution"
        case .illegal: "Illegal"
        }
    }

    var symbolName: String {
        switch self {
        case .watching: "shield.lefthalf.filled"
        case .authorised: "checkmark.seal.fill"
        case .unverified: "exclamationmark.triangle.fill"
        case .illegal: "xmark.octagon.fill"
        }
    }

    var isWarning: Bool {
        self == .unverified || self == .illegal
    }
}
