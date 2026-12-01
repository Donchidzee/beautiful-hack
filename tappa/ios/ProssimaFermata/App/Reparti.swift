import Foundation

/// «Dove ci si cura in Italia», from the Ministry of Health open data (posti letto per ospedale e disciplina, 2023,
/// IODL 2.0), reduced by prototipo/shared/strumenti/reparti.mjs: per specialty and region, how many hospitals have that
/// ward and in which towns. No hospital is ever named, no therapy either: only whether care exists and where.
struct Reparti: Decodable {
    struct InRegione: Decodable { let ospedali: Int; let comuni: [String: Int] }
    struct Disciplina: Decodable { let nome: String; let regioni: [String: InRegione] }
    let fonte: Fonte
    let discipline: [String: Disciplina]

    static let shared: Reparti? = {
        guard let url = Bundle.main.url(forResource: "reparti", withExtension: "json"), let dati = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Reparti.self, from: dati)
    }()

    /// The first rule whose keyword is in the illness's name wins: rules go from the most specific to the most general.
    static func codici(per malattia: String, regole: [RegolaSpecialita]) -> [String] {
        let n = Testo.normalizza(malattia)
        return Array((regole.first { $0.parole.contains { n.contains($0) } }?.codici ?? []).prefix(3))
    }

    static func elenco(_ voci: [String]) -> String {
        guard voci.count > 1 else { return voci.first ?? "" }
        return voci.dropLast().joined(separator: ", ") + " e " + voci.last!
    }

    /// The lines of the section, in plain Italian.
    func righe(malattia: String, regione: String?, testi d: DoveTesti, regole: [RegolaSpecialita]) -> [String] {
        let codici = Self.codici(per: malattia, regole: regole).filter { discipline[$0] != nil }
        guard !codici.isEmpty else { return [d.nonSo] }
        let nomi = codici.compactMap { discipline[$0]?.nome }
        var righe = [d.reparti.replacingOccurrences(of: "{specialita}", with: Self.elenco(nomi))]
        let origine = Regioni.tutte.first { $0.nome == regione }
        for codice in codici {
            guard let disc = discipline[codice] else { continue }
            let nome = disc.nome.prefix(1).uppercased() + disc.nome.dropFirst()
            let totale = disc.regioni.values.reduce(0) { $0 + $1.ospedali }
            if let origine {
                if let qui = disc.regioni[origine.nome], qui.ospedali > 0 {
                    let comuni = qui.comuni.sorted { $0.value > $1.value }.prefix(3).map(\.key)
                    righe.append(d.riga.replacingOccurrences(of: "{specialita}", with: nome).replacingOccurrences(of: "{n}", with: "\(qui.ospedali)")
                        .replacingOccurrences(of: "{regione}", with: origine.nome).replacingOccurrences(of: "{comuni}", with: Self.elenco(comuni))
                        .replacingOccurrences(of: "{tot}", with: "\(totale)"))
                } else {
                    let vicine = Regioni.tutte
                        .filter { (disc.regioni[$0.nome]?.ospedali ?? 0) > 0 }
                        .sorted { Registro.distanza(origine.lat, origine.lon, $0.lat, $0.lon) < Registro.distanza(origine.lat, origine.lon, $1.lat, $1.lon) }
                        .prefix(2)
                        .map { "\($0.nome) (\(disc.regioni[$0.nome]?.ospedali ?? 0))" }
                    righe.append(d.rigaNessuno.replacingOccurrences(of: "{specialita}", with: nome).replacingOccurrences(of: "{regione}", with: origine.nome)
                        .replacingOccurrences(of: "{altre}", with: vicine.joined(separator: ", ")))
                }
            } else {
                righe.append(d.rigaItalia.replacingOccurrences(of: "{specialita}", with: nome).replacingOccurrences(of: "{tot}", with: "\(totale)"))
            }
        }
        if origine == nil { righe.append(d.senzaRegione) }
        // «1 ospedali» → «1 ospedale»: the texts are written for the plural.
        return righe.map { $0.replacingOccurrences(of: #"\b1 ospedali\b"#, with: "1 ospedale", options: .regularExpression) }
    }
}
