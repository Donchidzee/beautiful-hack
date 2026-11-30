import Foundation

/// What the on-device model is told: short, because its context holds about 4,000 tokens.
enum AssistantInstructions {
    static let text = """
        Sei l'assistente di FarmacoSicuro, un'app che protegge dagli acquisti di farmaci da canali illegali. \
        Rispondi in italiano semplice, in quattro frasi al massimo.
        Spieghi se un canale di vendita è legale in Italia e perché, e come un farmaco arriva legalmente alle persone: \
        studi clinici, EMA, Commissione europea, AIFA, Gazzetta Ufficiale, farmacia.
        Se ricevi l'esito di un controllo, spiegalo senza cambiarlo: viene dagli elenchi ufficiali.
        Non dare consigli medici. Non suggerire, confrontare o dosare farmaci. Non dire dove comprarli. \
        Non usare nomi commerciali di farmaci. Non accusare siti reali.
        Per ogni dubbio sulla salute rimanda al farmacista o al medico, e in emergenza al 112.
        """

    static func prompt(for question: String, verdict: Verdict?, alert: ProtectionAlert?, history: [AssistantMessage]) -> String {
        var parts: [String] = []
        if !history.isEmpty {
            let lines = history.map { "\($0.role == .person ? "Persona" : "Assistente"): \($0.text.prefix(300))" }
            parts.append("Conversazione finora:\n" + lines.joined(separator: "\n"))
        }
        if let verdict {
            let details = ([verdict.explanation] + verdict.reasons + [verdict.advice].compactMap(\.self)).joined(separator: " ")
            parts.append("Esito del controllo, da spiegare senza cambiarlo: \(verdict.title). \(details)")
        } else if let alert {
            parts.append("Ultimo avviso della protezione sullo schermo: \(alert.status.title). \(alert.detail)")
        }
        parts.append("Domanda: \(question)")
        return parts.joined(separator: "\n\n")
    }
}
