import Foundation

/// Decides a verdict from the official lists alone: the AI never decides.
nonisolated struct RulesEngine: Sendable {
    static let shared = RulesEngine(lists: .bundled)

    /// Medicine names on screen are one to three words long.
    private static let longestName = 3

    let lists: OfficialLists

    func check(_ text: String) -> Verdict {
        let screen = ScreenText(text)
        let medicines = medicines(on: screen)
        let signs = WarningSign.allCases.filter { $0.phrases.contains(where: screen.contains) }
        let seller = screen.host.map { SellerMatch(host: $0, sellers: lists.sellers) } ?? .unknown
        let isSale = screen.offersSale || signs.contains(.noPrescription) || signs.contains(.chatOrder)
        let kind: Verdict.Kind = if seller == .impersonation {
            .impersonation
        } else if seller == .lookalike, isSale || !medicines.isEmpty {
            .lookalike
        } else if isSale, medicines.contains(where: { $0.supply == .prescription }) {
            .illegalSale
        } else if seller == .authorised {
            .authorisedSeller
        } else if isSale, !medicines.isEmpty {
            .unverifiedSeller
        } else {
            .nothingFound
        }
        return Verdict(kind: kind, host: screen.host, medicines: medicines, signs: signs)
    }

    /// The longest name at each position wins, and each active ingredient counts once.
    private func medicines(on screen: ScreenText) -> [Medicine] {
        var found: [Medicine] = []
        var index = screen.words.startIndex
        while index < screen.words.endIndex {
            let longest = min(Self.longestName, screen.words.endIndex - index)
            let match = (1...longest).reversed().lazy.compactMap { length in
                medicine(named: screen.words[index..<index + length].joined(separator: " "), on: screen).map { (length, $0) }
            }.first
            if let (_, medicine) = match, !found.contains(where: { $0.ingredient == medicine.ingredient }) {
                found.append(medicine)
            }
            index += match?.0 ?? 1
        }
        return found
    }

    private func medicine(named name: String, on screen: ScreenText) -> Medicine? {
        if name.count >= 6, let supply = lists.ingredients[name] {
            return Medicine(ingredient: name, supply: supply)
        }
        // Many brands are everyday words: they count only beside a dose, a form or a medical word.
        guard name.count >= 4, screen.hasMedicineContext, let brand = lists.brands[name] else { return nil }
        return Medicine(ingredient: brand.ingredients, supply: brand.supply)
    }
}
