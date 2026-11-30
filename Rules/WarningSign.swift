import Foundation

/// A sign of an illegal channel, whatever the medicine.
nonisolated enum WarningSign: CaseIterable, Sendable {
    case noPrescription
    case chatOrder
    case unusualPayment
    case anonymousShipping

    var reason: String {
        switch self {
        case .noPrescription: "Promette il farmaco senza ricetta."
        case .chatOrder: "Si ordina in chat, su WhatsApp o Telegram."
        case .unusualPayment: "Chiede di pagare con criptovalute o gift card."
        case .anonymousShipping: "Promette una spedizione anonima o discreta."
        }
    }

    /// The phrases that give it away, as they read once folded.
    var phrases: [String] {
        switch self {
        case .noPrescription: ["senza ricetta", "no ricetta", "nessuna ricetta", "senza prescrizione"]
        case .chatOrder: ["whatsapp", "telegram", "ordina in chat", "scrivici in privato"]
        case .unusualPayment: ["bitcoin", "crypto", "criptovalut", "gift card"]
        case .anonymousShipping: ["spedizione discreta", "spedizione anonima", "pacco anonimo", "confezione anonima"]
        }
    }
}
