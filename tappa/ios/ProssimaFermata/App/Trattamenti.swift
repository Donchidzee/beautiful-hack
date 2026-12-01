import Foundation

/// «Cure autorizzate»: whether medicines authorised in Europe (EMA) have the illness among their indications, how many
/// are on the Italian market and how many the national health service pays for (AIFA, class A or H). Joined on the ATC
/// code by prototipo/shared/strumenti/trattamenti.mjs. Counts only: no medicine is ever named (rules 2, 5, 9).
enum Trattamenti {
    private struct Dati: Decodable { let medicinali: [[Riga]] }
    private enum Riga: Decodable {
        case testo(String), numero(Int)
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let n = try? c.decode(Int.self) { self = .numero(n) } else { self = .testo(try c.decode(String.self)) }
        }
    }
    /// (indication text, authorised in Italy, class A or H)
    private static let medicinali: [(String, Bool, Bool)] = {
        guard let url = Bundle.main.url(forResource: "trattamenti", withExtension: "json"),
              let dati = try? Data(contentsOf: url), let d = try? JSONDecoder().decode(Dati.self, from: dati) else { return [] }
        return d.medicinali.compactMap { r in
            guard r.count == 4, case .testo(let t) = r[0], case .numero(let it) = r[2], case .numero(let ssn) = r[3] else { return nil }
            return (t, it == 1, ssn == 1)
        }
    }()

    static func conta(_ termine: String) -> (europa: Int, italia: Int, ssn: Int) {
        let chiave = " " + termine.lowercased().replacingOccurrences(of: "[^a-z0-9]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces) + " "
        guard chiave.count > 4 else { return (0, 0, 0) }
        let trovati = medicinali.filter { $0.0.contains(chiave) }
        return (trovati.count, trovati.filter(\.1).count, trovati.filter(\.2).count)
    }

    static func righe(termine: String?, malattia: String, testi t: TrattamentiTesti) -> [String] {
        guard let termine, !termine.isEmpty else { return [t.senzaTermine] }
        let n = conta(termine)
        guard n.europa > 0 else { return [t.nessuno.replacingOccurrences(of: "{malattia}", with: malattia)] }
        return [t.trovati.replacingOccurrences(of: "{n}", with: "\(n.europa)").replacingOccurrences(of: "{malattia}", with: malattia),
                t.italia.replacingOccurrences(of: "{it}", with: "\(n.italia)").replacingOccurrences(of: "{ssn}", with: "\(n.ssn)"),
                t.medico]
    }
}
