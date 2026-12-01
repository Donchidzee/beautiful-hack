import Foundation
import CoreLocation

/// «Studi sulla mappa», after the EMA trial map (trialmap.ema.europa.eu): where an illness is studied, in Italy and in
/// the world, from two official public registries queried live with the illness's English name only:
///   • CTIS, the EU's Clinical Trials Information System (EMA): every trial authorised in the EU since 2023;
///   • ClinicalTrials.gov (U.S. National Library of Medicine): trials worldwide, with each site's coordinates.
/// Only the code, status, phase, condition, age groups and start date are read: never a title, a sponsor, a product or
/// a hospital's name (rule 2), never whether the person fits a study (rule 7): that is the doctor's call (rule 8).
/// Same algorithms as shared/test/contenuti.test.js and StudiMappa.kt.

struct StudioMappa: Identifiable, Hashable {
    var id: String { fonte + codice }
    let codice: String
    let fonte: String
    let stato: String
    let aperto: Bool
    let fase: String
    let condizione: String
    let eta: String
    let inizio: String
}

struct LuogoStudi: Identifiable {
    let id: String
    let nome: String
    let paese: String
    let lat: Double
    let lon: Double
    /// A whole country (CTIS gives the town only after one call per trial: outside Italy we group by country).
    let tuttoIlPaese: Bool
    var studi: [StudioMappa]
    var aperto: Bool { studi.contains { $0.aperto } }
    var coordinate: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }
}

struct EsitoMappa {
    var luoghi: [LuogoStudi] = []
    var studi = 0
    var centri = 0
    var errori = 0
}

/// shared/luoghi.json: Italian towns' points and countries' Italian names and centres.
final class Luoghi {
    static let shared = Luoghi()
    private(set) var comuni: [String: (String, Double, Double)] = [:]
    private(set) var paesi: [String: (String, Double, Double)] = [:]

    private init() {
        guard let url = Bundle.main.url(forResource: "luoghi", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        func leggi(_ chiave: String) -> [String: (String, Double, Double)] {
            var esito: [String: (String, Double, Double)] = [:]
            for (k, v) in json[chiave] as? [String: [Any]] ?? [:] {
                if v.count == 3, let nome = v[0] as? String, let la = (v[1] as? NSNumber)?.doubleValue, let lo = (v[2] as? NSNumber)?.doubleValue {
                    esito[k] = (nome, la, lo)
                }
            }
            return esito
        }
        comuni = leggi("comuni")
        paesi = leggi("paesi")
    }

    /// «Milano (MI)», «ROMA», «San Giovanni Rotondo FG» → the town in the register, or nil.
    func comuneItaliano(_ citta: String) -> (String, Double, Double)? {
        let parole = Testo.normalizza(citta).split(separator: " ").map(String.init)
        let senzaSigla = parole.count > 1 && parole.last?.count == 2 ? Array(parole.dropLast()) : parole
        for p in [parole, senzaSigla] {
            var n = p.count
            while n >= 1 {
                let nome = p.prefix(n).joined(separator: " ")
                if nome.count >= 4, let c = comuni[nome] { return c }
                n -= 1
            }
        }
        return nil
    }
}

enum StudiMappa {
    /// «Therapeutic confirmatory (Phase III)», «PHASE2,PHASE3» → "3", "2-3": the keys of `mappa.fasi`.
    static func fase(_ testo: String) -> String {
        let t = testo.uppercased()
        func c(_ schema: String) -> Bool { t.range(of: schema, options: .regularExpression) != nil }
        if c(#"PHASE ?I AND PHASE ?II\b(?! AND)|PHASE1.*PHASE2|PHASE ?I/II\b"#) { return "1-2" }
        if c(#"PHASE ?II AND PHASE ?III|PHASE2.*PHASE3|PHASE ?II/III"#) { return "2-3" }
        if c(#"PHASE ?IV\b|PHASE4"#) { return "4" }
        if c(#"PHASE ?III\b|PHASE3"#) { return "3" }
        if c(#"PHASE ?II\b|PHASE2"#) { return "2" }
        if c(#"PHASE ?I\b|PHASE1"#) { return "1" }
        return "altro"
    }

    private static func breve(_ s: String, _ n: Int = 120) -> String {
        let t = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespaces)
        return t.count > n ? String(t.prefix(n - 1)) + "…" : t
    }

    /// Both registries, each on its own: if one does not answer, the other is still shown.
    static func cerca(_ termine: String, soloAperti: Bool, testi t: MappaTesti) async -> EsitoMappa {
        async let europa = ctis(termine, soloAperti: soloAperti, testi: t)
        async let mondo = clinicalTrials(termine, soloAperti: soloAperti, testi: t)
        let parti = await [europa, mondo]
        var perChiave: [String: LuogoStudi] = [:]
        var esito = EsitoMappa()
        var codici = Set<String>()
        for parte in parti {
            guard let (luoghi, centri) = parte else { esito.errori += 1; continue }
            esito.centri += centri
            for l in luoghi {
                codici.formUnion(l.studi.map(\.id))
                if var gia = perChiave[l.id] {
                    gia.studi += l.studi.filter { s in !gia.studi.contains { $0.id == s.id } }
                    perChiave[l.id] = gia
                } else {
                    perChiave[l.id] = l
                }
            }
        }
        esito.luoghi = Array(perChiave.values)
        esito.studi = codici.count
        return esito
    }

    private static func richiesta(_ url: URL, corpo: [String: Any]? = nil) async throws -> Any {
        var r = URLRequest(url: url)
        r.timeoutInterval = 25
        if let corpo {
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try JSONSerialization.data(withJSONObject: corpo)
        }
        let (dati, risposta) = try await URLSession.shared.data(for: r)
        guard (risposta as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONSerialization.jsonObject(with: dati)
    }

    /// CTIS: the search gives each trial's countries with their number of sites; for trials in Italy one more call gives
    /// the towns. Outside Italy the sites are grouped by country, like the EMA map's «View sites by: Country».
    /// CTIS searches the words of its own condition text: «ampulla of vater» finds nothing, «vater» finds the trial.
    /// When the full term finds nothing, each specific word is tried (≥ 5 letters, not in `mappa.paroleGeneriche`).
    static func paroleCtis(_ termine: String, generiche: [String]) -> [String] {
        termine.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init).filter { $0.count >= 5 && !generiche.contains($0) }
    }

    /// A ClinicalTrials.gov study counts only if its conditions or keywords contain a specific word of the term
    /// (shared/test/contenuti.test.js `pertinente`); a term with no specific word keeps every study.
    static func pertinente(_ termine: String, _ condizioni: [String], generiche: [String]) -> Bool {
        let parole = paroleCtis(termine, generiche: generiche)
        if parole.isEmpty { return true }
        let testo = condizioni.joined(separator: " ").lowercased()
        return parole.contains { testo.contains($0) }
    }

    private static func ctis(_ termine: String, soloAperti: Bool, testi t: MappaTesti) async -> ([LuogoStudi], Int)? {
        guard let url = URL(string: "https://euclinicaltrials.eu/ctis-public-api/search") else { return nil }
        func cerca(_ parole: String) async -> [[String: Any]]? {
            let corpo: [String: Any] = [
                "pagination": ["page": 1, "size": 100],
                "sort": ["property": "decisionDate", "direction": "DESC"],
                "searchCriteria": ["medicalCondition": parole, "status": soloAperti ? [4] : [2, 3, 4, 5]],
            ]
            return (try? await richiesta(url, corpo: corpo) as? [String: Any])?["data"] as? [[String: Any]]
        }
        guard var prove = await cerca(termine) else { return nil }
        if prove.isEmpty {
            var visti = Set<String>()
            for parola in paroleCtis(termine, generiche: t.paroleGeneriche) {
                for p in await cerca(parola) ?? [] where visti.insert(p["ctNumber"] as? String ?? "").inserted { prove.append(p) }
            }
        }
        let luoghi = Luoghi.shared
        var perChiave: [String: LuogoStudi] = [:]
        var centri = 0
        var inItalia: [(StudioMappa, Int)] = []
        for p in prove {
            guard let codice = p["ctNumber"] as? String else { continue }
            let codiceStato = (p["ctStatus"] as? NSNumber)?.intValue ?? 0
            let eta = (p["ageGroup"] as? String ?? "").replacingOccurrences(of: "years", with: "anni")
            let studio = StudioMappa(
                codice: codice, fonte: "CTIS",
                stato: t.stati["ctis\(codiceStato)"] ?? "", aperto: codiceStato == 4,
                fase: t.fasi[fase(p["trialPhase"] as? String ?? "")] ?? "", condizione: breve(p["conditions"] as? String ?? ""),
                eta: eta, inizio: p["startDateEU"] as? String ?? "")
            for voce in p["trialCountries"] as? [String] ?? [] {
                let parti = voce.split(separator: ":")
                let paese = String(parti.first ?? "")
                let numero = parti.count > 1 ? Int(parti[1]) ?? 1 : 1
                if paese == "Italy" { inItalia.append((studio, numero)); continue }
                guard let (nome, la, lo) = luoghi.paesi[paese] else { continue }
                centri += numero
                let chiave = "paese|\(paese)"
                perChiave[chiave, default: LuogoStudi(id: chiave, nome: nome, paese: nome, lat: la, lon: lo, tuttoIlPaese: true, studi: [])].studi.append(studio)
            }
        }
        // Italy: the towns of each trial's Italian sites (at most 25 trials, in parallel).
        let italia = luoghi.paesi["Italy"] ?? ("Italia", 41.9, 12.5)
        let citta: [(StudioMappa, [String])] = await withTaskGroup(of: (StudioMappa, [String]).self) { gruppo in
            for (studio, _) in inItalia.prefix(25) {
                gruppo.addTask {
                    guard let u = URL(string: "https://euclinicaltrials.eu/ctis-public-api/retrieve/\(studio.codice)"),
                          let d = try? await richiesta(u) as? [String: Any] else { return (studio, []) }
                    let parti = ((d["authorizedApplication"] as? [String: Any])?["authorizedPartsII"] as? [[String: Any]]) ?? []
                    let siti = parti.filter { (($0["mscInfo"] as? [String: Any])?["countryName"] as? String) == "Italy" }
                        .flatMap { $0["trialSites"] as? [[String: Any]] ?? [] }
                    return (studio, siti.compactMap { (($0["organisationAddressInfo"] as? [String: Any])?["address"] as? [String: Any])?["city"] as? String })
                }
            }
            var tutti: [(StudioMappa, [String])] = []
            for await x in gruppo { tutti.append(x) }
            return tutti
        }
        for (studio, nomi) in citta {
            let punti = nomi.isEmpty ? [nil] : nomi.map { luoghi.comuneItaliano($0) }
            for punto in punti {
                centri += 1
                let (nome, la, lo) = punto ?? italia
                let chiave = punto == nil ? "paese|Italy" : "Italia|" + Testo.normalizza(nome)
                perChiave[chiave, default: LuogoStudi(id: chiave, nome: nome, paese: "Italia", lat: la, lon: lo, tuttoIlPaese: punto == nil, studi: [])]
                    .studi.append(studio)
            }
        }
        let luoghiUnici = perChiave.values.map { l -> LuogoStudi in
            var u = l
            u.studi = Array(Set(l.studi)).sorted { $0.codice > $1.codice }
            return u
        }
        return (luoghiUnici, centri)
    }

    /// ClinicalTrials.gov: every site with its point; in Italy the town is matched to the register for one pin per town.
    private static func clinicalTrials(_ termine: String, soloAperti: Bool, testi t: MappaTesti) async -> ([LuogoStudi], Int)? {
        var c = URLComponents(string: "https://clinicaltrials.gov/api/v2/studies")
        let stati = soloAperti ? "RECRUITING|NOT_YET_RECRUITING" : "RECRUITING|NOT_YET_RECRUITING|ACTIVE_NOT_RECRUITING|ENROLLING_BY_INVITATION"
        c?.queryItems = [
            URLQueryItem(name: "query.cond", value: termine),
            URLQueryItem(name: "filter.overallStatus", value: stati),
            URLQueryItem(name: "pageSize", value: "200"),
            URLQueryItem(name: "fields", value: "NCTId,OverallStatus,Phase,Condition,Keyword,MinimumAge,MaximumAge,StartDate,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint"),
        ]
        guard let url = c?.url, let json = try? await richiesta(url) as? [String: Any] else { return nil }
        let luoghi = Luoghi.shared
        var perChiave: [String: LuogoStudi] = [:]
        var centri = 0
        for s in json["studies"] as? [[String: Any]] ?? [] {
            let sezione = s["protocolSection"] as? [String: Any] ?? [:]
            guard let nct = (sezione["identificationModule"] as? [String: Any])?["nctId"] as? String else { continue }
            let fasi = ((sezione["designModule"] as? [String: Any])?["phases"] as? [String] ?? []).joined(separator: ",")
            let moduloCondizioni = sezione["conditionsModule"] as? [String: Any] ?? [:]
            let elenco = moduloCondizioni["conditions"] as? [String] ?? []
            // The registry's synonyms reach further than the illness: keep the study only if it names it.
            guard pertinente(termine, elenco + (moduloCondizioni["keywords"] as? [String] ?? []), generiche: t.paroleGeneriche) else { continue }
            let condizioni = elenco.joined(separator: ", ")
            let idoneita = sezione["eligibilityModule"] as? [String: Any] ?? [:]
            let minima = (idoneita["minimumAge"] as? String)?.replacingOccurrences(of: " Years", with: "")
            let massima = (idoneita["maximumAge"] as? String)?.replacingOccurrences(of: " Years", with: "")
            let eta = [minima.map { "da \($0)" }, massima.map { "a \($0)" }].compactMap { $0 }.joined(separator: " ") + (minima ?? massima != nil ? " anni" : "")
            let inizio = ((sezione["statusModule"] as? [String: Any])?["startDateStruct"] as? [String: Any])?["date"] as? String ?? ""
            for l in (sezione["contactsLocationsModule"] as? [String: Any])?["locations"] as? [[String: Any]] ?? [] {
                let statoSito = l["status"] as? String ?? ""
                if soloAperti && statoSito != "RECRUITING" && statoSito != "NOT_YET_RECRUITING" { continue }
                guard let g = l["geoPoint"] as? [String: Any], let la = g["lat"] as? Double, let lo = g["lon"] as? Double else { continue }
                let paeseEN = l["country"] as? String ?? ""
                let citta = l["city"] as? String ?? ""
                var nome = citta, lat = la, lon = lo
                // «Rome» in ClinicalTrials.gov, «Roma» in CTIS: one dot per town.
                if paeseEN == "Italy", let (n, a, b) = luoghi.comuneItaliano(Registro.cittaItaliano[citta] ?? citta) { nome = n; lat = a; lon = b }
                else if let it = Registro.cittaItaliano[citta] { nome = it }
                let paese = luoghi.paesi[paeseEN]?.0 ?? paeseEN
                let chiave = (paeseEN == "Italy" ? "Italia" : paeseEN) + "|" + Testo.normalizza(nome)
                let studio = StudioMappa(codice: nct, fonte: "ClinicalTrials.gov",
                                         stato: t.stati[statoSito] ?? statoSito, aperto: statoSito == "RECRUITING",
                                         fase: t.fasi[fase(fasi)] ?? "", condizione: breve(condizioni), eta: eta, inizio: inizio)
                centri += 1
                var luogo = perChiave[chiave] ?? LuogoStudi(id: chiave, nome: nome, paese: paese, lat: lat, lon: lon, tuttoIlPaese: false, studi: [])
                if !luogo.studi.contains(studio) { luogo.studi.append(studio) }
                perChiave[chiave] = luogo
            }
        }
        return (Array(perChiave.values), centri)
    }
}

/// The map's state: shared by the «Studi» tab and the chat's «Vedi sulla mappa».
@MainActor
final class MappaStudi: ObservableObject {
    @Published var testo = ""
    @Published var soloAperti = true
    @Published private(set) var esito: EsitoMappa?
    @Published private(set) var termine: String?
    @Published private(set) var cercando = false
    @Published private(set) var messaggio: String?
    /// Set by the chat to open the «Studi» tab.
    @Published var apri = false

    let testi = Contenuti.shared.mappa

    /// The person's words → the registries' English (on-device model, then the dictionary, then the words as written).
    /// A chosen suggestion brings its own English name ([inglese]): no guess.
    func cerca(_ parole: String? = nil, inglese noto: String? = nil) {
        if let parole { testo = parole }
        let domanda = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !domanda.isEmpty, !cercando else { return }
        cercando = true
        messaggio = nil
        Task {
            var inglese = noto ?? ""
            if inglese.isEmpty { inglese = await ModelloSulTelefono.capisci(domanda: Contenuti.shared.ai.prefissoMalattia + domanda)?.inglese ?? "" }
            if inglese.trimmingCharacters(in: .whitespaces).isEmpty, let (_, en) = Contenuti.shared.dalDizionario(domanda) { inglese = en }
            if inglese.trimmingCharacters(in: .whitespaces).isEmpty { inglese = OnboardingView.soloNome(domanda) }
            guard !inglese.isEmpty else {
                cercando = false
                messaggio = testi.nonCapito
                return
            }
            termine = inglese
            let e = await StudiMappa.cerca(inglese, soloAperti: soloAperti, testi: testi)
            esito = e
            cercando = false
            if e.errori == 2 { messaggio = testi.errore }
            else if e.luoghi.isEmpty { messaggio = testi.nessuno.replacingOccurrences(of: "{condizione}", with: domanda) }
        }
    }
}
