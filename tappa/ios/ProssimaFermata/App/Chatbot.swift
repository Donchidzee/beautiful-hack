import Foundation

/// «Chiedi a Tappa». Safety first: the guards answer before anything else (emergency → 112; doses, diagnosis,
/// eligibility, buying online → the doctor, the pharmacist or AIFA). Then nearby pharmacies (Farmacie.swift).
/// «Una cura per…» searches the public trial registry.
/// Otherwise the knowledge base answers, always with its source; on iPhones with Apple Intelligence an on-device model rephrases that answer from the note only,
/// and its text is checked before it is shown. Nothing leaves the phone.
enum Instradatore {
    struct Esito { let categoria: String; let guardia: Guardia?; let voce: Voce? }

    static func instrada(_ domanda: String, in c: Contenuti) -> Esito {
        let d = Testo.normalizza(domanda)
        for g in c.guardie where d.range(of: g.schema, options: .regularExpression) != nil {
            return Esito(categoria: g.id, guardia: g, voce: nil)
        }
        if d.range(of: c.farmacie.schema, options: .regularExpression) != nil {
            return Esito(categoria: "farmacie", guardia: nil, voce: nil)
        }
        if d.range(of: c.ricerca.schema, options: .regularExpression) != nil {
            return Esito(categoria: "ricerca", guardia: nil, voce: nil)
        }
        var migliore: Voce?
        var punti = 0
        for v in c.conoscenza {
            let p = v.parole.filter { d.contains(Testo.normalizza($0)) }.count
            if p > punti { migliore = v; punti = p }
        }
        if let migliore { return Esito(categoria: migliore.id, guardia: nil, voce: migliore) }
        return Esito(categoria: "nonSo", guardia: nil, voce: nil)
    }
}

struct Messaggio: Identifiable, Equatable {
    let id = UUID()
    let daUtente: Bool
    let testo: String
    var fonte: Fonte? = nil
    var azione: String? = nil
    var daModello = false
    var siti: [SitoStudio] = []
    var altreFonti: [Fonte] = []
    var nota: String? = nil
    var farmacie: [FarmaciaTrovata] = []
    var richiestaFarmacia: RichiestaFarmacia? = nil
    /// The illness of a registry search: «Vedi sulla mappa» opens the trial map on it.
    var malattiaCercata: String? = nil

    static func == (a: Messaggio, b: Messaggio) -> Bool { a.id == b.id }
}

@MainActor
final class Chatbot: ObservableObject {
    @Published private(set) var messaggi: [Messaggio]
    @Published private(set) var staPensando = false
    let contenuti: Contenuti
    let modelloDisponibile: Bool

    init(contenuti: Contenuti = .shared) {
        self.contenuti = contenuti
        modelloDisponibile = ModelloSulTelefono.disponibile
        messaggi = []
    }

    func chiedi(_ testo: String) {
        let domanda = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !domanda.isEmpty, !staPensando else { return }
        messaggi.append(Messaggio(daUtente: true, testo: domanda))
        let esito = Instradatore.instrada(domanda, in: contenuti)
        if let g = esito.guardia {
            messaggi.append(Messaggio(daUtente: false, testo: g.risposta, fonte: g.fonte, azione: g.azione, altreFonti: g.altreFonti ?? []))
            return
        }
        if esito.categoria == "farmacie" {
            lavora { await self.rispostaFarmacie(domanda, capita: nil) }
            return
        }
        if esito.categoria == "ricerca" {
            staPensando = true
            Task {
                let risposta = await rispostaRicerca(domanda)
                staPensando = false
                messaggi.append(risposta)
            }
            return
        }
        guard let voce = esito.voce else {
            // In the person's own words («mi serve qualcuno che mi spieghi una medicina, qui vicino»): the on-device
            // model says whether it is a pharmacy question; otherwise «non lo so».
            guard modelloDisponibile else {
                messaggi.append(Messaggio(daUtente: false, testo: contenuti.nonSo))
                return
            }
            lavora {
                if let capita = await ModelloSulTelefono.capisciFarmacia(domanda: domanda), capita.farmacia {
                    return await self.rispostaFarmacie(domanda, capita: capita)
                }
                return Messaggio(daUtente: false, testo: self.contenuti.nonSo)
            }
            return
        }
        guard modelloDisponibile else {
            messaggi.append(Messaggio(daUtente: false, testo: voce.risposta, fonte: voce.fonte, altreFonti: voce.altreFonti ?? []))
            return
        }
        staPensando = true
        Task {
            let riformulata = await ModelloSulTelefono.riformula(domanda: domanda, nota: voce.risposta)
            staPensando = false
            if let riformulata, Self.ammessa(riformulata, nota: voce.risposta, vietate: contenuti.vietate) {
                messaggi.append(Messaggio(daUtente: false, testo: riformulata, fonte: voce.fonte, daModello: true, altreFonti: voce.altreFonti ?? []))
            } else {
                messaggi.append(Messaggio(daUtente: false, testo: voce.risposta, fonte: voce.fonte, altreFonti: voce.altreFonti ?? []))
            }
        }
    }

    private func lavora(_ risposta: @escaping () async -> Messaggio) {
        staPensando = true
        Task {
            let m = await risposta()
            staPensando = false
            messaggi.append(m)
        }
    }

    /// «Dov'è la farmacia più vicina?»: the town from the words (or the model), the position only if already allowed.
    private func rispostaFarmacie(_ domanda: String, capita: FarmaciaCapita?) async -> Messaggio {
        let t = contenuti.farmacie
        var r = Farmacie.richiesta(domanda, testi: t)
        var capita = capita
        if r.comune == nil, capita == nil, modelloDisponibile { capita = await ModelloSulTelefono.capisciFarmacia(domanda: domanda) }
        if let capita {
            if r.comune == nil, !capita.luogo.isEmpty {
                r.comune = ElencoFarmacie.shared.comune(nome: capita.luogo, testi: t)
                if r.comune == nil { r.luogoScritto = capita.luogo }
            }
            r.aPiedi = r.aPiedi || capita.aPiedi
        }
        let posizione = Posizione.shared.autorizzata ? await Posizione.shared.attuale() : nil
        return Farmacie.risposta(r, posizione: posizione, testi: t)
    }

    /// «Usa la mia posizione»: the system asks once; then the same question is answered with the position.
    func usaPosizione(per richiesta: RichiestaFarmacia?) {
        guard !staPensando else { return }
        let t = contenuti.farmacie
        var r = richiesta ?? RichiestaFarmacia()
        r.comune = nil
        r.luogoScritto = nil
        messaggi.append(Messaggio(daUtente: true, testo: t.usaPosizione))
        lavora {
            guard await Posizione.shared.chiediPermesso(), let p = await Posizione.shared.attuale() else {
                return Messaggio(daUtente: false, testo: t.posizioneNegata, fonte: t.fonte)
            }
            return Farmacie.risposta(r, posizione: p, testi: t)
        }
    }

    /// «Dove la trovo?»: the open studies in the public registry, the nearest centre to the person's region, the doctor.
    private func rispostaRicerca(_ domanda: String) async -> Messaggio {
        let r = contenuti.ricerca
        var capita = await ModelloSulTelefono.capisci(domanda: domanda)
        if capita?.inglese.trimmingCharacters(in: .whitespaces).isEmpty ?? true, case let (nome, inglese)? = contenuti.dalDizionario(domanda) {
            capita = MalattiaCapita(malattia: nome, inglese: inglese, ingleseGenerale: "", italianoGenerale: "")
        }
        // No model and not in the dictionary: search with the name as typed (gene names and acronyms work as they are).
        if capita?.inglese.trimmingCharacters(in: .whitespaces).isEmpty ?? true, let scritto = Self.nomeScritto(domanda) {
            capita = MalattiaCapita(malattia: scritto, inglese: scritto, ingleseGenerale: "", italianoGenerale: "")
        }
        guard let capita, !capita.inglese.trimmingCharacters(in: .whitespaces).isEmpty else {
            return Messaggio(daUtente: false, testo: r.nonCapito)
        }
        let regione = Regioni.trova(in: Testo.normalizza(domanda))
        do {
            var esito = try await Registro.cerca(capita.inglese, campo: "query.cond", da: regione)
            if esito.totale == 0 { esito = try await Registro.cerca(capita.inglese, campo: "query.term", da: regione) }
            var etichetta = capita.malattia
            var righe: [String] = []
            if esito.totale == 0, !capita.ingleseGenerale.trimmingCharacters(in: .whitespaces).isEmpty {
                let generale = try await Registro.cerca(capita.ingleseGenerale, campo: "query.cond", da: regione)
                if generale.totale > 0 {
                    righe.append(r.nessuno.replacingOccurrences(of: "{condizione}", with: capita.malattia) + " "
                                 + r.allargo.replacingOccurrences(of: "{generale}", with: capita.italianoGenerale))
                    esito = generale
                    etichetta = capita.italianoGenerale
                }
            }
            if esito.totale == 0 {
                righe.append(r.nessuno.replacingOccurrences(of: "{condizione}", with: etichetta))
            } else if esito.studiItalia > 0 {
                righe.append(r.italia.replacingOccurrences(of: "{n}", with: "\(esito.studiItalia)").replacingOccurrences(of: "{condizione}", with: etichetta))
            } else {
                let paesi = esito.paesi.prefix(4).map { "\($0.nome) (\($0.studi))" }.joined(separator: ", ")
                righe.append(r.estero.replacingOccurrences(of: "{condizione}", with: etichetta).replacingOccurrences(of: "{paesi}", with: paesi))
            }
            if let primo = esito.siti.first, let km = primo.km, km < 10 {
                righe.append(r.vicinoZona.replacingOccurrences(of: "{luogo}", with: "\(primo.citta), \(primo.paese)"))
            } else if let primo = esito.siti.first, let km = primo.km {
                righe.append(r.vicino.replacingOccurrences(of: "{luogo}", with: "\(primo.citta), \(primo.paese)").replacingOccurrences(of: "{km}", with: "\(km)"))
            } else if regione == nil, esito.totale > 0 {
                righe.append(r.chiediRegione)
            }
            righe.append(r.chiusura)
            var messaggio = Messaggio(daUtente: false, testo: righe.joined(separator: "\n\n"), fonte: r.fonte)
            messaggio.siti = Array(esito.siti.prefix(3))
            messaggio.malattiaCercata = capita.malattia
            messaggio.nota = r.privacy
            return messaggio
        } catch {
            return Messaggio(daUtente: false, testo: r.errore)
        }
    }

    /// «C'è una cura per CFTR? Vivo in Puglia» → «CFTR»: the words after «per», «su» or «contro», up to the
    /// punctuation or «vivo/abito in».
    static func nomeScritto(_ domanda: String) -> String? {
        guard let r = domanda.range(of: #"(?i)\b(per|contro|sulla|sullo|sul|su)\s+(.+)$"#, options: .regularExpression) else { return nil }
        var resto = String(domanda[r]).replacingOccurrences(of: #"(?i)^(per|contro|sulla|sullo|sul|su)\s+"#, with: "", options: .regularExpression)
        if let fine = resto.range(of: #"(?i)[?.!,;]|\b(vivo|abito|sono)\b"#, options: .regularExpression) { resto = String(resto[..<fine.lowerBound]) }
        let nome = OnboardingView.soloNome(resto).trimmingCharacters(in: .whitespaces)
        return nome.count >= 2 ? nome : nil
    }

    /// The model's text is shown only if it is short, has no forbidden phrase (advice, eligibility, doses, prices)
    /// and every number in it is already in the note: no invented figures.
    static func ammessa(_ testo: String, nota: String, vietate: String) -> Bool {
        let t = Testo.normalizza(testo)
        guard !t.isEmpty, testo.count <= 500, t.range(of: vietate, options: .regularExpression) == nil else { return false }
        let notaNormalizzata = Testo.normalizza(nota)
        let numeri = try? NSRegularExpression(pattern: "[0-9]+")
        let intero = NSRange(t.startIndex..., in: t)
        for m in numeri?.matches(in: t, range: intero) ?? [] {
            guard let r = Range(m.range, in: t) else { return false }
            if !notaNormalizzata.contains(t[r]) { return false }
        }
        return true
    }

    /// The test questions shared with Node and Kotlin: same routing, same expected answers.
    func autotest() -> [String] {
        contenuti.prove.compactMap { p in
            let ottenuto = Instradatore.instrada(p.domanda, in: contenuti).categoria
            return ottenuto == p.atteso ? nil : "«\(p.domanda)»: atteso \(p.atteso), ottenuto \(ottenuto)"
        }
    }
}
