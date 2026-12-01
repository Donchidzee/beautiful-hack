import Foundation

/// One open study's site, as shown in the chat: code, city, country, distance. No title, no sponsor (rule 2).
struct SitoStudio: Identifiable, Hashable {
    let nct: String
    let citta: String
    let paese: String
    let inItalia: Bool
    let km: Int?
    var id: String { nct + "|" + citta }
}

struct EsitoRegistro {
    let totale: Int
    let studiItalia: Int
    let siti: [SitoStudio]
    let paesi: [(nome: String, studi: Int)]
}

/// Italian regions with their capital's coordinates, to say how far a centre is. Matched on whole words in the question.
enum Regioni {
    struct Regione { let nome: String; let alias: [String]; let lat: Double; let lon: Double }

    static let tutte: [Regione] = [
        Regione(nome: "Abruzzo", alias: ["abruzzo", "l aquila", "pescara", "chieti", "teramo"], lat: 42.3498, lon: 13.3995),
        Regione(nome: "Basilicata", alias: ["basilicata", "potenza", "matera"], lat: 40.6404, lon: 15.8056),
        Regione(nome: "Calabria", alias: ["calabria", "catanzaro", "reggio calabria", "cosenza"], lat: 38.9098, lon: 16.5877),
        Regione(nome: "Campania", alias: ["campania", "napoli", "salerno", "caserta", "avellino", "benevento"], lat: 40.8518, lon: 14.2681),
        Regione(nome: "Emilia-Romagna", alias: ["emilia", "romagna", "bologna", "modena", "parma"], lat: 44.4949, lon: 11.3426),
        Regione(nome: "Friuli-Venezia Giulia", alias: ["friuli", "trieste", "udine"], lat: 45.6495, lon: 13.7768),
        Regione(nome: "Lazio", alias: ["lazio", "roma"], lat: 41.9028, lon: 12.4964),
        Regione(nome: "Liguria", alias: ["liguria", "genova"], lat: 44.4056, lon: 8.9463),
        Regione(nome: "Lombardia", alias: ["lombardia", "milano", "bergamo", "brescia", "pavia"], lat: 45.4642, lon: 9.1900),
        Regione(nome: "Marche", alias: ["marche", "ancona"], lat: 43.6158, lon: 13.5189),
        Regione(nome: "Molise", alias: ["molise", "campobasso"], lat: 41.5603, lon: 14.6627),
        Regione(nome: "Piemonte", alias: ["piemonte", "torino"], lat: 45.0703, lon: 7.6869),
        Regione(nome: "Puglia", alias: ["puglia", "bari", "lecce", "foggia", "taranto"], lat: 41.1171, lon: 16.8719),
        Regione(nome: "Sardegna", alias: ["sardegna", "cagliari", "sassari"], lat: 39.2238, lon: 9.1217),
        Regione(nome: "Sicilia", alias: ["sicilia", "palermo", "catania", "messina"], lat: 38.1157, lon: 13.3615),
        Regione(nome: "Toscana", alias: ["toscana", "firenze", "pisa", "siena"], lat: 43.7696, lon: 11.2558),
        Regione(nome: "Trentino-Alto Adige", alias: ["trentino", "alto adige", "trento", "bolzano"], lat: 46.0748, lon: 11.1217),
        Regione(nome: "Umbria", alias: ["umbria", "perugia"], lat: 43.1107, lon: 12.3908),
        Regione(nome: "Valle d'Aosta", alias: ["valle d aosta", "aosta"], lat: 45.7375, lon: 7.3154),
        Regione(nome: "Veneto", alias: ["veneto", "venezia", "verona", "padova"], lat: 45.4408, lon: 12.3155),
    ]

    static func trova(in testoNormalizzato: String) -> Regione? {
        for r in tutte {
            for a in r.alias where testoNormalizzato.range(of: "\\b\(a)\\b", options: .regularExpression) != nil { return r }
        }
        return nil
    }
}

/// The public API of ClinicalTrials.gov, an organisers' resource. Only the condition's name in English is sent;
/// sponsors, contacts and titles are not even requested.
enum Registro {
    private static let paesiItaliano: [String: String] = [
        "Italy": "Italia", "United States": "Stati Uniti", "Switzerland": "Svizzera", "France": "Francia", "Germany": "Germania",
        "Spain": "Spagna", "United Kingdom": "Regno Unito", "Belgium": "Belgio", "Netherlands": "Paesi Bassi", "Austria": "Austria",
        "China": "Cina", "Canada": "Canada", "Turkey (Türkiye)": "Turchia", "Egypt": "Egitto", "Denmark": "Danimarca",
        "Sweden": "Svezia", "Poland": "Polonia", "Portugal": "Portogallo", "Greece": "Grecia", "Czechia": "Cechia",
        "Israel": "Israele", "Japan": "Giappone", "Australia": "Australia", "Brazil": "Brasile", "Norway": "Norvegia",
        "Finland": "Finlandia", "Ireland": "Irlanda", "Hungary": "Ungheria", "Romania": "Romania", "Algeria": "Algeria",
        "Korea, Republic of": "Corea del Sud", "India": "India", "Mexico": "Messico", "Slovenia": "Slovenia", "Croatia": "Croazia",
    ]

    /// The registry writes Italian cities in English («Naples»): the chat says them in Italian.
    static let cittaItaliano: [String: String] = [
        "Naples": "Napoli", "Rome": "Roma", "Milan": "Milano", "Turin": "Torino", "Florence": "Firenze", "Genoa": "Genova",
        "Padua": "Padova", "Venice": "Venezia", "Mantua": "Mantova", "Syracuse": "Siracusa", "Lausanne": "Losanna",
        "Geneva": "Ginevra", "Zurich": "Zurigo", "Munich": "Monaco di Baviera", "Lisbon": "Lisbona", "London": "Londra",
    ]

    /// The registry's coordinates are sometimes wrong (on 30 November it put a Milan centre in Umbria). For the regional
    /// capitals we know where the city is: if the registry's point is more than 50 km away, the city's own point wins.
    private static let capitali: [String: (Double, Double)] = ["l aquila": (42.3498, 13.3995), "potenza": (40.6404, 15.8056), "catanzaro": (38.9098, 16.5877), "napoli": (40.8518, 14.2681), "bologna": (44.4949, 11.3426), "trieste": (45.6495, 13.7768), "roma": (41.9028, 12.4964), "genova": (44.4056, 8.9463), "milano": (45.4642, 9.19), "ancona": (43.6158, 13.5189), "campobasso": (41.5603, 14.6627), "torino": (45.0703, 7.6869), "bari": (41.1171, 16.8719), "cagliari": (39.2238, 9.1217), "palermo": (38.1157, 13.3615), "firenze": (43.7696, 11.2558), "trento": (46.0748, 11.1217), "perugia": (43.1107, 12.3908), "aosta": (45.7375, 7.3154), "venezia": (45.4408, 12.3155)]

    static func coordinate(citta: String, lat: Double?, lon: Double?) -> (Double, Double)? {
        if let nota = capitali[Testo.normalizza(citta)] {
            if let lat, let lon, distanza(lat, lon, nota.0, nota.1) <= 50 { return (lat, lon) }
            return nota
        }
        if let lat, let lon { return (lat, lon) }
        return nil
    }

    static func cerca(_ termine: String, campo: String, da origine: Regioni.Regione?) async throws -> EsitoRegistro {
        guard var componenti = URLComponents(string: "https://clinicaltrials.gov/api/v2/studies") else { throw URLError(.badURL) }
        componenti.queryItems = [
            URLQueryItem(name: campo, value: termine),
            URLQueryItem(name: "filter.overallStatus", value: "RECRUITING|NOT_YET_RECRUITING"),
            URLQueryItem(name: "pageSize", value: "1000"),
            URLQueryItem(name: "countTotal", value: "true"),
            URLQueryItem(name: "fields", value: "NCTId,LocationCountry,LocationCity,LocationStatus,LocationGeoPoint"),
        ]
        guard let url = componenti.url else { throw URLError(.badURL) }
        var richiesta = URLRequest(url: url)
        richiesta.timeoutInterval = 20
        let (dati, risposta) = try await URLSession.shared.data(for: richiesta)
        guard (risposta as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let json = (try JSONSerialization.jsonObject(with: dati)) as? [String: Any] ?? [:]
        let studi = json["studies"] as? [[String: Any]] ?? []
        var siti: [SitoStudio] = []
        var perPaese: [String: Set<String>] = [:]
        for studio in studi {
            let sezione = studio["protocolSection"] as? [String: Any] ?? [:]
            let nct = (sezione["identificationModule"] as? [String: Any])?["nctId"] as? String ?? ""
            let luoghi = (sezione["contactsLocationsModule"] as? [String: Any])?["locations"] as? [[String: Any]] ?? []
            for luogo in luoghi {
                if let stato = luogo["status"] as? String, stato != "RECRUITING", stato != "NOT_YET_RECRUITING" { continue }
                let paese = luogo["country"] as? String ?? ""
                perPaese[paese, default: []].insert(nct)
                let citta = luogo["city"] as? String ?? ""
                let g = luogo["geoPoint"] as? [String: Any]
                var km: Int?
                if let o = origine, paese == "Italy" || g != nil,
                   let punto = paese == "Italy" ? coordinate(citta: cittaItaliano[citta] ?? citta, lat: g?["lat"] as? Double, lon: g?["lon"] as? Double)
                                                : (g?["lat"] as? Double).flatMap { la in (g?["lon"] as? Double).map { (la, $0) } } {
                    km = distanza(o.lat, o.lon, punto.0, punto.1)
                }
                siti.append(SitoStudio(nct: nct, citta: cittaItaliano[citta] ?? citta, paese: paesiItaliano[paese] ?? paese,
                                       inItalia: paese == "Italy", km: km))
            }
        }
        siti.sort { a, b in
            if a.inItalia != b.inItalia { return a.inItalia }
            return (a.km ?? Int.max) < (b.km ?? Int.max)
        }
        var visti = Set<String>()
        siti = siti.filter { visti.insert($0.nct).inserted }      // one site per study, the nearest
        let paesi = perPaese.map { (nome: paesiItaliano[$0.key] ?? $0.key, studi: $0.value.count) }.sorted { $0.studi > $1.studi }
        return EsitoRegistro(totale: json["totalCount"] as? Int ?? studi.count, studiItalia: perPaese["Italy"]?.count ?? 0,
                             siti: siti, paesi: paesi)
    }

    static func distanza(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Int {
        let p1 = lat1 * .pi / 180, p2 = lat2 * .pi / 180, dp = p2 - p1, dl = (lon2 - lon1) * .pi / 180
        let h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
        return Int((2 * 6371 * asin(min(1, sqrt(h)))).rounded())
    }
}
