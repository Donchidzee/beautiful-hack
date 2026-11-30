import Foundation

extension ProtectionStatus {
    /// The status a verdict raises, or nil when it's worth no alert.
    init?(_ verdict: Verdict) {
        switch verdict.kind {
        case .illegalSale, .impersonation: self = .illegal
        case .lookalike, .unverifiedSeller: self = .unverified
        case .authorisedSeller: self = .authorised
        case .nothingFound: return nil
        }
    }
}
