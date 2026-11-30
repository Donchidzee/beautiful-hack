import Foundation

/// A mock history until threats are saved: made-up .example sites, so no real site is accused.
extension ProtectionAlert {
    static let samples = [
        sample(.illegalSale, host: "pillole-veloci.example", hoursAgo: 0.2, medicine: "semaglutide", supply: .prescription, signs: [.noPrescription, .chatOrder]),
        sample(.impersonation, host: "farmacia-centrale.it.offerte.example", hoursAgo: 1.6, medicine: "ibuprofene", signs: [.unusualPayment]),
        sample(.lookalike, host: "farmaciia-online.example", hoursAgo: 26, medicine: "paracetamolo"),
        sample(.unverifiedSeller, host: nil, hoursAgo: 50, medicine: "ibuprofene", signs: [.chatOrder]),
        sample(.illegalSale, host: "dimagrisci-subito.example", hoursAgo: 75, medicine: "orlistat", supply: .prescription, signs: [.anonymousShipping]),
        sample(.unverifiedSeller, host: "parafarmacia-24.example", hoursAgo: 98, medicine: "paracetamolo"),
        sample(.lookalike, host: "farmaciaonline-it.example", hoursAgo: 123, medicine: "ibuprofene"),
        sample(.illegalSale, host: nil, hoursAgo: 146, medicine: "sildenafil", supply: .prescription, signs: [.noPrescription, .unusualPayment]),
    ]

    private static func sample(
        _ kind: Verdict.Kind,
        host: String?,
        hoursAgo: Double,
        medicine: String,
        supply: Supply = .withoutPrescription,
        signs: [WarningSign] = []
    ) -> ProtectionAlert {
        ProtectionAlert(
            verdict: Verdict(kind: kind, host: host, medicines: [Medicine(ingredient: medicine, supply: supply)], signs: signs),
            date: .now.addingTimeInterval(-hoursAgo * 3600),
            isMadeUp: true
        )
    }
}
