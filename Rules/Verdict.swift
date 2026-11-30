import Foundation

/// What the rules decided about a shop or an ad, with the words shown for it.
nonisolated struct Verdict: Hashable, Sendable {
    enum Kind: Sendable {
        case illegalSale
        case impersonation
        case lookalike
        case unverifiedSeller
        case authorisedSeller
        case nothingFound
    }

    let kind: Kind
    let host: String?
    let medicines: [Medicine]
    let signs: [WarningSign]

    var title: String {
        switch kind {
        case .illegalSale: "Illegal Sale in Italy"
        case .impersonation: "Site Posing as an Authorized Pharmacy"
        case .lookalike: "Suspicious Address"
        case .unverifiedSeller: "Unverified Seller"
        case .authorisedSeller: "Authorized Seller"
        case .nothingFound: "No Medicine Found"
        }
    }

    /// A few words, for lists.
    var shortTitle: String {
        switch kind {
        case .illegalSale: "Illegal Sale"
        case .impersonation: "Posing as a Pharmacy"
        case .lookalike: "Suspicious Address"
        case .unverifiedSeller: "Unverified Seller"
        case .authorisedSeller: "Authorized Seller"
        case .nothingFound: "No Medicine Found"
        }
    }

    var explanation: String {
        switch kind {
        case .illegalSale: "This medicine needs a prescription, so no website can sell it in Italy."
        case .impersonation: "The address copies an authorized pharmacy's, but it's a different site."
        case .lookalike: "It looks like an authorized seller's address, but it's a different site."
        case .unverifiedSeller: "This site isn't on the Italian Ministry of Health's list of authorized sellers."
        case .authorisedSeller: "This site is on the Italian Ministry of Health's list of authorized sellers."
        case .nothingFound: "Nothing on screen offers a medicine for sale."
        }
    }
}
