import Foundation

/// The names the trial map suggests while the person types, like the EMA trial map: Tappa's dictionary and Orphanet's
/// nomenclature of rare diseases (shared/suggerimenti.json, built by shared/strumenti/suggerimenti.mjs), each with the
/// registries' English term, so a chosen suggestion is searched exactly. Same algorithm as `suggerisci()` in
/// shared/test/contenuti.test.js and Suggerimenti.kt.
struct Suggerimento: Identifiable, Hashable {
    var id: String { nome }
    let nome: String
    let inglese: String
    /// The synonym that matched, when it was not the main name («Ampulloma»).
    let sinonimo: String?
}

final class Suggerimenti {
    static let shared = Suggerimenti()

    private struct Voce { let nome: String; let inglese: String; let nomi: [(testo: String, normale: String, parole: [String])] }
    private let voci: [Voce]
    private let nDizionario = Contenuti.shared.dizionario.count

    private init() {
        guard let url = Bundle.main.url(forResource: "suggerimenti", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { voci = []; return }
        voci = (json["voci"] as? [[Any]] ?? []).compactMap { v in
            guard v.count == 3, let nome = v[0] as? String, let inglese = v[1] as? String else { return nil }
            let tutti = [nome] + (v[2] as? [String] ?? [])
            return Voce(nome: nome, inglese: inglese, nomi: tutti.map { n in
                let normale = Testo.normalizza(n)
                return (n, normale, normale.split(separator: " ").map(String.init))
            })
        }
    }

    func suggerisci(_ scritto: String, quanti: Int = 6) -> [Suggerimento] {
        let q = Testo.normalizza(scritto)
        guard q.count >= 2 else { return [] }
        let pezzi = q.split(separator: " ").map(String.init)
        var trovati: [(Suggerimento, Int, Int, Int)] = []
        for (i, v) in voci.enumerated() {
            for n in v.nomi where pezzi.allSatisfy({ p in n.parole.contains { $0.hasPrefix(p) } }) {
                trovati.append((Suggerimento(nome: v.nome, inglese: v.inglese, sinonimo: n.testo == v.nome ? nil : n.testo),
                                n.normale.hasPrefix(q) ? 0 : 1, i < nDizionario ? 0 : 1, n.normale.count))
                break
            }
        }
        trovati.sort { ($0.1, $0.2, $0.3) < ($1.1, $1.2, $1.3) }
        return trovati.prefix(quanti).map(\.0)
    }
}
