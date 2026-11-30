import Foundation

/// What the protection last saw.
nonisolated enum ProtectionStatus: String, Codable, Hashable, Sendable {
    case watching
    case authorised
    case unverified
    case illegal

    var title: String {
        switch self {
        case .watching: "Protezione attiva"
        case .authorised: "Venditore autorizzato"
        case .unverified: "Venditore non verificato"
        case .illegal: "Vendita illegale in Italia"
        }
    }

    /// One word, for the Dynamic Island.
    var shortTitle: String {
        switch self {
        case .watching: "Attiva"
        case .authorised: "OK"
        case .unverified: "Attenzione"
        case .illegal: "Illegale"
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
