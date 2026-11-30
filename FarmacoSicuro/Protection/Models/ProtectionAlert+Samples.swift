import Foundation

/// A mock history until threats are saved: made-up .example sites, so no real site is accused.
extension ProtectionAlert {
    static let samples = [
        sample(.illegalSale, host: "pillole-veloci.example", hoursAgo: 0.2),
        sample(.impersonation, host: "farmacia-centrale.it.offerte.example", hoursAgo: 1.6),
        sample(.lookalike, host: "farmaciia-online.example", hoursAgo: 26),
        sample(.unverifiedSeller, host: nil, hoursAgo: 50),
        sample(.illegalSale, host: "dimagrisci-subito.example", hoursAgo: 75),
        sample(.unverifiedSeller, host: "parafarmacia-24.example", hoursAgo: 98),
        sample(.lookalike, host: "farmaciaonline-it.example", hoursAgo: 123),
        sample(.illegalSale, host: nil, hoursAgo: 146),
    ]

    private static func sample(_ kind: Verdict.Kind, host: String?, hoursAgo: Double) -> ProtectionAlert {
        ProtectionAlert(
            verdict: Verdict(kind: kind, host: host, medicines: [], signs: []),
            date: .now.addingTimeInterval(-hoursAgo * 3600)
        )
    }
}
