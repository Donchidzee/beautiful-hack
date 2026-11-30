import Foundation

/// A medicine found on screen, named by its active ingredient: the challenge rules allow no trade names.
nonisolated struct Medicine: Hashable, Sendable {
    let ingredient: String
    let supply: Supply

    var reason: String {
        let name = ingredient.prefix(1).uppercased() + ingredient.dropFirst()
        return switch supply {
        case .prescription: "\(name): serve la ricetta, secondo l'elenco AIFA."
        case .withoutPrescription: "\(name): si vende senza ricetta, secondo l'elenco AIFA."
        case .depends: "\(name): alcune confezioni richiedono la ricetta, secondo l'elenco AIFA."
        }
    }
}
