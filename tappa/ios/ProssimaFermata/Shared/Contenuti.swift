import Foundation

// The shared content (prototipo/shared/contenuti.json): one source of truth for iOS, Android and the Node tests.
struct Fonte: Codable, Hashable { let nome: String; let url: String }
struct TappaInfo: Codable, Hashable { let id: String; let breve: String; let titolo: String; let testo: String; let umore: String }
struct Esempio: Codable { let principioAttivo: String; let etichetta: String; let okEuropeo: String; let passo: Int }
struct PassoInfo: Codable, Hashable { let id: String; let breve: String; let titolo: String; let frase: String; let umore: String; let tappe: [String] }
struct Intanto: Codable { let titolo: String; let testo: String; let domande: [String] }
struct DomandaOnboarding: Codable, Hashable {
    let id: String; let testo: String; let aiuto: String?; let risposte: [String]
    /// The distance question when the region was skipped: only «in tutta Italia» or «anche all'estero».
    let testoSenzaRegione: String?; let risposteSenzaRegione: [Int]?
}
struct PerTeTesti: Codable {
    let titoli: [String]
    let cerca, trovati, entro, nessunoItalia, nessuno, vicino, vicinoZona, medico, senzaMalattia, aggiungi, senzaTermine: String
}
struct Onboarding: Codable {
    let intro: [String]
    let iniziamo, salta: String
    let domande: [DomandaOnboarding]
    let commenti: [String: String]
    let conferma, confermaSi, confermaNo, nonCapita, sintomi, fine, riepilogo, inizia, privacy: String
    let perTe: PerTeTesti
    let accessibilita: AccessibilitaOnboarding
    func domanda(_ id: String) -> DomandaOnboarding { domande.first { $0.id == id } ?? domande[0] }
}
/// What VoiceOver and TalkBack say in the onboarding (shared, so both apps say the same).
struct AccessibilitaOnboarding: Codable {
    let tappaDice, haiRisposto, progresso, benvenuto, scrive, saltaAiuto, campoMalattia, campoAiuto, invia, regioniAiuto, chiama112, riepilogo: String
}
/// The on-device model's instructions, shared with Android so both models get the same rules.
struct IstruzioniAI: Codable { let capisci, capisciFormato, riformula, prefissoMalattia: String }
struct RegolaSpecialita: Codable { let parole: [String]; let codici: [String] }
struct DoveTesti: Codable {
    let titolo, reparti, riga, rigaNessuno, rigaItalia, senzaRegione, nonSo, medico: String
    let fonte: Fonte
}
struct TrattamentiTesti: Codable {
    let titolo, trovati, italia, nessuno, senzaTermine, limite, medico: String
    let fonti: [Fonte]
}
struct Ricerca: Codable {
    let schema, nessuno, allargo, italia, estero, vicino, vicinoZona, chiediRegione, chiusura, privacy, nonCapito, errore: String
    let fonte: Fonte
}
/// «Dov'è la farmacia più vicina?»: the chat's texts and limits, shared with Android and the Node test.
struct FarmacieTesti: Codable {
    let schema, aPiediSchema: String
    let preposizioni, nonComuni: [String]
    let aPiediKm, raggioKm: Double
    let quante: Int
    let vicine, vicineAPiedi, lontaneAPiedi, comune, comuneVicine, tempo, chiediLuogo, luogoNonTrovato, posizioneNegata,
        nessunaVicina, chiusura, privacy, usaPosizione, capisci, capisciFormato: String
    let fonte: Fonte
}
/// «Studi sulla mappa»: the trial map's texts (CTIS and ClinicalTrials.gov), shared with Android and the Node test.
struct MappaTesti: Codable {
    let tab, titolo, intro, campo, esempio, cerca, soloAperti, studi, centri, legendaAperto, legendaAltro, caricamento, cercato,
        nessuno, errore, nonCapito, unoQui, tantiQui, paeseNota, codice, fase, eta, inizio, condizione, medico, condividi,
        messaggioMedico, privacy, vediMappa, suggerimentiFonte, suggerimentiAiuto, ancheDetto: String
    let paroleGeneriche: [String]
    /// The registry's name for «Manda al tuo medico»: the code and the registry, never a link.
    let registri: [String: String]
    let stati: [String: String]
    let fasi: [String: String]
    let fonti: [Fonte]
}
/// «Dove si studia»: the home's tracker, from the same places as the map (livello 0…4 indexes titoli and frasi).
struct DoveSiStudiaTesti: Codable {
    let titolo, conteggio, cerca, errore, medico: String
    let passi, titoli, frasi, europa: [String]
}
/// The home-screen widget and the guide that explains how to add it.
struct WidgetTesti: Codable {
    let nome, descrizione, vuoto, aggiornato, apri, guidaTitolo, guidaIntro, anteprima, iphoneTitolo, androidTitolo, aggiungiOra, nota: String
    let iphone, android: [String]
}
struct Guardia: Codable { let id: String; let schema: String; let risposta: String; let azione: String?; let fonte: Fonte?; let altreFonti: [Fonte]? }
struct Voce: Codable { let id: String; let parole: [String]; let risposta: String; let fonte: Fonte?; let altreFonti: [Fonte]? }
struct Prova: Codable { let domanda: String; let atteso: String }
struct Mascotte: Codable { let nome: String; let saluto: String }
struct Riferimento: Codable { let giorni: Int; let testo: String; let dettaglio: String; let fonte: Fonte }

struct Contenuti: Codable {
    let app: String
    let avvertenza: String
    let mascotte: Mascotte
    let riferimento: Riferimento
    let tappe: [TappaInfo]
    let esempio: Esempio
    let passi: [PassoInfo]
    let tempo: String
    let intanto: Intanto
    let dettagliTitolo: String
    let guardie: [Guardia]
    let ricerca: Ricerca
    let farmacie: FarmacieTesti
    let mappa: MappaTesti
    let doveSiStudia: DoveSiStudiaTesti
    let widget: WidgetTesti
    let onboarding: Onboarding
    let dizionario: [String: String]
    let ai: IstruzioniAI
    let specialita: [RegolaSpecialita]
    let dove: DoveTesti
    let trattamenti: TrattamentiTesti
    let vietate: String
    let conoscenza: [Voce]
    let nonSo: String
    let suggerimenti: [String]
    let prove: [Prova]

    static let shared: Contenuti = {
        guard let url = Bundle.main.url(forResource: "contenuti", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let contenuti = try? JSONDecoder().decode(Contenuti.self, from: data)
        else { fatalError("contenuti.json missing or invalid in \(Bundle.main.bundlePath)") }
        return contenuti
    }()

    /// Fallback when the on-device model is not available: the longest known Italian name in the text, and its
    /// English term for the registry. Returns (Italian name, English term).
    func dalDizionario(_ testo: String) -> (String, String)? {
        let t = Testo.normalizza(testo)
        let trovate = dizionario.keys.filter { t.range(of: "\\b\($0)\\b", options: .regularExpression) != nil }
        guard let chiave = trovate.max(by: { $0.count < $1.count }), let inglese = dizionario[chiave] else { return nil }
        return (chiave, inglese)
    }

    func tappa(_ indice: Int) -> TappaInfo { tappe[min(max(indice, 0), tappe.count - 1)] }
    func passo(_ indice: Int) -> PassoInfo { passi[min(max(indice, 0), passi.count - 1)] }

    /// The first official stop of a step: the details list highlights it.
    func primaTappa(delPasso indice: Int) -> Int {
        tappe.firstIndex { $0.id == passo(indice).tappe.first } ?? 0
    }

    /// «7 mesi», «1 mese», «meno di un mese»: people read months, not days.
    static func mesi(daGiorni giorni: Int) -> String {
        let mesi = Int((Double(giorni) / 30.44).rounded())
        switch mesi {
        case ..<1: return "meno di un mese"
        case 1: return "1 mese"
        default: return "\(mesi) mesi"
        }
    }

    func fraseTempo(oggi: Date = .now) -> String {
        tempo.replacingOccurrences(of: "{mesi}", with: Self.mesi(daGiorni: giorniDallOkEuropeo(oggi: oggi)))
    }

    /// Days from the example's European approval to today, in Rome's calendar.
    func giorniDallOkEuropeo(oggi: Date = .now) -> Int {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: "Europe/Rome") ?? .current
        let formato = DateFormatter()
        formato.calendar = calendario
        formato.timeZone = calendario.timeZone
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.dateFormat = "yyyy-MM-dd"
        guard let inizio = formato.date(from: esempio.okEuropeo) else { return 0 }
        let giorni = calendario.dateComponents([.day], from: calendario.startOfDay(for: inizio), to: calendario.startOfDay(for: oggi)).day
        return max(0, giorni ?? 0)
    }
}

enum Testo {
    /// Same normalisation as Node and Kotlin: lowercase, no accents, everything outside a-z 0-9 % € becomes a space.
    static func normalizza(_ s: String) -> String {
        let senzaAccenti = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it_IT")).lowercased()
        return senzaAccenti
            .replacingOccurrences(of: "[^a-z0-9%€]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}
