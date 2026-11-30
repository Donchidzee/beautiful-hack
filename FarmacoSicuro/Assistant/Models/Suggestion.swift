import Foundation

/// The questions offered in an empty conversation, each with an answer written in advance.
enum Suggestion: CaseIterable, Identifiable {
    case authorisedPharmacy
    case prescriptionOnline
    case newMedicine

    var id: Self { self }

    var question: String {
        switch self {
        case .authorisedPharmacy: "Come riconosco una farmacia online autorizzata?"
        case .prescriptionOnline: "Perché non posso comprarlo online?"
        case .newMedicine: "Come arriva un nuovo farmaco in Italia?"
        }
    }

    var writtenAnswer: String {
        switch self {
        case .authorisedPharmacy:
            "Le farmacie online autorizzate sono nell'elenco del Ministero della Salute e mostrano il logo comune UE: toccandolo, si apre la loro scheda sul sito del Ministero. Online possono vendere solo farmaci senza ricetta."
        case .prescriptionOnline:
            "In Italia i farmaci con ricetta non si possono vendere online. Chi li vende così non è una farmacia autorizzata, e il prodotto può essere falso o pericoloso. Con la ricetta del medico lo trovi in farmacia."
        case .newMedicine:
            "Dopo gli studi clinici, l'EMA valuta il farmaco e la Commissione europea lo autorizza. Poi l'AIFA decide prezzo e rimborso, e la decisione esce in Gazzetta Ufficiale. In media servono 393 giorni dall'autorizzazione europea: ogni passaggio è in Percorso."
        }
    }
}
