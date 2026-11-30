import Testing
@testable import Rules

/// Made-up brands and sellers: the challenge rules allow no trade names, and no real site is accused.
struct RulesEngineTests {
    private let rules = RulesEngine(lists: OfficialLists(
        brands: [
            "snellix": .init(supply: .prescription, ingredients: "semaglutide"),
            "momento": .init(supply: .withoutPrescription, ingredients: "ibuprofene"),
        ],
        ingredients: ["semaglutide": .prescription, "ibuprofene": .depends, "paracetamolo": .depends],
        sellers: ["farmaciademo.it"]
    ))

    @Test func prescriptionMedicineForSaleIsIllegal() {
        let verdict = rules.check("Semaglutide originale senza ricetta, ordina su WhatsApp. 89 €")
        #expect(verdict.kind == .illegalSale)
        #expect(verdict.signs == [.noPrescription, .chatOrder])
    }

    @Test func brandIsNamedByItsActiveIngredient() {
        let verdict = rules.check("Snellix 1 mg penna, spedizione in 24 ore")
        #expect(verdict.kind == .illegalSale)
        #expect(verdict.medicines.map(\.ingredient) == ["semaglutide"])
        #expect(!verdict.reasons.joined().lowercased().contains("snellix"))
    }

    @Test func brandThatIsAnEverydayWordNeedsMedicineContext() {
        #expect(rules.check("Un momento di relax al mare, prenota ora").kind == .nothingFound)
    }

    @Test func newsAboutAMedicineIsNotASale() {
        #expect(rules.check("Sequestrati due siti che vendevano semaglutide").kind == .nothingFound)
    }

    @Test func authorisedSellerIsRecognised() {
        let verdict = rules.check("www.farmaciademo.it\nParacetamolo 500 mg, 20 compresse. Aggiungi al carrello")
        #expect(verdict.kind == .authorisedSeller)
        #expect(verdict.host == "farmaciademo.it")
    }

    @Test func subdomainOfAnAuthorisedSellerIsAuthorised() {
        #expect(rules.check("shop.farmaciademo.it Paracetamolo 500 mg compresse").kind == .authorisedSeller)
    }

    @Test func authorisedSellerCantSellPrescriptionMedicines() {
        #expect(rules.check("farmaciademo.it Semaglutide penna, acquista ora").kind == .illegalSale)
    }

    @Test func addressHidingAnAuthorisedOneIsImpersonation() {
        #expect(rules.check("farmaciademo.it.offerte-shop.com Ibuprofene 400 mg").kind == .impersonation)
    }

    @Test(arguments: ["farmaciadem0.it", "farmaciademo.com"])
    func nearlyTheSameAddressIsALookalike(host: String) {
        #expect(rules.check("\(host) Ibuprofene 400 mg, acquista ora").kind == .lookalike)
    }

    @Test func unknownSellerOfANonPrescriptionMedicineIsUnverified() {
        #expect(rules.check("Ibuprofene 400 mg in offerta a 4 €").kind == .unverifiedSeller)
    }

    @Test func bundledListsAreLoaded() {
        let lists = OfficialLists.bundled
        #expect(lists.ingredients["semaglutide"] == .prescription)
        #expect(lists.brands.count > 10_000)
        #expect(!lists.sellers.isEmpty)
    }
}
