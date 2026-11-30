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
        case .illegalSale: "Vendita illegale in Italia"
        case .impersonation: "Sito che si spaccia per una farmacia autorizzata"
        case .lookalike: "Indirizzo sospetto"
        case .unverifiedSeller: "Venditore non verificato"
        case .authorisedSeller: "Venditore autorizzato"
        case .nothingFound: "Nessun farmaco trovato"
        }
    }

    var explanation: String {
        switch kind {
        case .illegalSale: "Questo farmaco richiede la ricetta: in Italia nessun sito può venderlo online."
        case .impersonation: "L'indirizzo imita quello di una farmacia autorizzata, ma è un altro sito."
        case .lookalike: "Somiglia all'indirizzo di un venditore autorizzato, ma è un altro sito."
        case .unverifiedSeller: "Questo sito non è nell'elenco dei venditori autorizzati dal Ministero della Salute."
        case .authorisedSeller: "È nell'elenco dei venditori autorizzati dal Ministero della Salute."
        case .nothingFound: "Per un controllo, incolla il testo dell'annuncio o l'indirizzo del sito."
        }
    }

    var advice: String? {
        switch kind {
        case .illegalSale: "Puoi averlo solo in farmacia, con la ricetta del medico."
        case .impersonation: "Non comprare e non inserire i tuoi dati."
        case .lookalike: "Controlla l'indirizzo prima di comprare."
        case .unverifiedSeller: "Compra solo da venditori autorizzati o in farmacia."
        case .authorisedSeller: "Prima di pagare, controlla che il logo comune UE apra la pagina del Ministero."
        case .nothingFound: nil
        }
    }

    /// The medicines and the warning signs found, at most four.
    var reasons: [String] {
        Array((medicines.map(\.reason) + signs.map(\.reason)).prefix(4))
    }

    /// The verdict in plain words, for when Apple Intelligence can't answer.
    var summary: String {
        [explanation, advice].compactMap(\.self).joined(separator: " ")
    }
}
