import Foundation
import CoreLocation

/// «Dov'è la farmacia più vicina?». The Ministry of Health's register of pharmacies (shared/farmacie.json, built by
/// shared/strumenti/farmacie.mjs), searched on the phone: by the town written in the question, or by the person's
/// position when they allow it. The position never leaves the phone. The list is sorted by distance only: Tappa never
/// says which pharmacy is better, never where to buy a medicine (rules 2 and 5), and always sends to the pharmacist and
/// the 112 (rule 8). Same algorithm as shared/test/contenuti.test.js and Farmacie.kt.

struct FarmaciaTrovata: Identifiable, Hashable {
    let id = UUID()
    let indirizzo: String
    let comune: String
    /// 0 when the register has no reliable point (then there is no distance and the map searches the address).
    let lat: Double
    let lon: Double
    let km: Double?

    var mappa: URL? {
        var c = URLComponents(string: "https://maps.apple.com/")
        c?.queryItems = lat != 0
            ? [URLQueryItem(name: "ll", value: "\(lat),\(lon)"), URLQueryItem(name: "q", value: "Farmacia")]
            : [URLQueryItem(name: "q", value: "Farmacia, \(indirizzo), \(comune)")]
        return c?.url
    }
}

/// What the person asked, understood from their words (rules first, then the on-device model if it is there).
struct RichiestaFarmacia: Equatable {
    var comune: String?
    /// A place the person wrote that is not an Italian town (for example a neighbourhood): Tappa says so.
    var luogoScritto: String?
    var aPiedi = false
}

final class ElencoFarmacie {
    static let shared = ElencoFarmacie()

    let comuni: [String]
    private let righe: [(indirizzo: String, comune: Int, lat: Double, lon: Double)]
    private let indiceComuni: [String: Int]

    private init() {
        guard let url = Bundle.main.url(forResource: "farmacie", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { comuni = []; righe = []; indiceComuni = [:]; return }
        comuni = json["comuni"] as? [String] ?? []
        righe = (json["farmacie"] as? [[Any]] ?? []).compactMap { r in
            guard r.count == 4, let indirizzo = r[0] as? String, let comune = (r[1] as? NSNumber)?.intValue else { return nil }
            return (indirizzo, comune, (r[2] as? NSNumber)?.doubleValue ?? 0, (r[3] as? NSNumber)?.doubleValue ?? 0)
        }
        var indice: [String: Int] = [:]
        for (i, c) in comuni.enumerated() { indice[Testo.normalizza(c)] = i }
        indiceComuni = indice
    }

    /// The town in the question: after «a», «in», «vicino», «farmacie»…, the longest run of up to five words that is a
    /// town in the register and not a common word («ora», «paese»).
    func comune(in domanda: String, testi t: FarmacieTesti) -> String? {
        let parole = Testo.normalizza(domanda).split(separator: " ").map(String.init)
        for i in parole.indices where t.preposizioni.contains(parole[i]) {
            var n = min(5, parole.count - i - 1)
            while n >= 1 {
                let nome = parole[(i + 1)...(i + n)].joined(separator: " ")
                if let k = indiceComuni[nome], !t.nonComuni.contains(nome) { return comuni[k] }
                n -= 1
            }
        }
        return nil
    }

    /// A town's name as the model wrote it («Roma», «a Bologna»), if it is in the register.
    func comune(nome: String, testi t: FarmacieTesti) -> String? {
        let n = Testo.normalizza(nome)
        if let k = indiceComuni[n] { return comuni[k] }
        return comune(in: "a " + n, testi: t)
    }

    static func km(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
        let r = Double.pi / 180
        let x = pow(sin((c - a) * r / 2), 2) + cos(a * r) * cos(c * r) * pow(sin((d - b) * r / 2), 2)
        return 12742 * asin(sqrt(x))
    }

    private func trovata(_ r: (indirizzo: String, comune: Int, lat: Double, lon: Double), da p: CLLocationCoordinate2D?) -> FarmaciaTrovata {
        let km = (p != nil && r.lat != 0) ? Self.km(p!.latitude, p!.longitude, r.lat, r.lon) : nil
        return FarmaciaTrovata(indirizzo: r.indirizzo, comune: comuni[r.comune], lat: r.lat, lon: r.lon, km: km)
    }

    /// The pharmacies with a reliable point within [raggio] km, nearest first.
    func vicine(a p: CLLocationCoordinate2D, raggio: Double) -> [FarmaciaTrovata] {
        righe.filter { $0.lat != 0 }
            .map { trovata($0, da: p) }
            .filter { ($0.km ?? .infinity) <= raggio }
            .sorted { ($0.km ?? .infinity) < ($1.km ?? .infinity) }
    }

    /// All the pharmacies of a town; nearest first when the position is known, otherwise in the register's order.
    func nelComune(_ nome: String, da p: CLLocationCoordinate2D?) -> [FarmaciaTrovata] {
        guard let k = comuni.firstIndex(of: nome) else { return [] }
        let tutte = righe.filter { $0.comune == k }.map { trovata($0, da: p) }
        return p == nil ? tutte : tutte.sorted { ($0.km ?? .infinity) < ($1.km ?? .infinity) }
    }
}

enum Farmacie {
    static func richiesta(_ domanda: String, testi t: FarmacieTesti, elenco: ElencoFarmacie = .shared) -> RichiestaFarmacia {
        RichiestaFarmacia(comune: elenco.comune(in: domanda, testi: t),
                          aPiedi: Testo.normalizza(domanda).range(of: t.aPiediSchema, options: .regularExpression) != nil)
    }

    /// «350 metri», «1,4 km», «12 km».
    static func distanza(_ km: Double) -> String {
        if km < 1 { return "\(max(50, Int((km * 1000 / 50).rounded()) * 50)) metri" }
        if km < 10 { return String(format: "%.1f km", km).replacingOccurrences(of: ".", with: ",") }
        return "\(Int(km.rounded())) km"
    }

    /// Walking at 4.5 km/h, with a quarter more for the streets that are never straight.
    static func minuti(_ km: Double) -> Int { max(1, Int((km * 1.25 / 4.5 * 60).rounded())) }

    static func tempo(_ km: Double, testi t: FarmacieTesti) -> String {
        km <= t.aPiediKm ? t.tempo.replacingOccurrences(of: "{minuti}", with: "\(minuti(km))") : ""
    }

    /// The answer, in plain Italian, with up to [FarmacieTesti.quante] pharmacies, the closing (pharmacist, 112) and the source.
    static func risposta(_ r: RichiestaFarmacia, posizione p: CLLocationCoordinate2D?, testi t: FarmacieTesti,
                         elenco: ElencoFarmacie = .shared) -> Messaggio {
        func riempi(_ s: String, _ valori: [String: String]) -> String {
            valori.reduce(s) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        }
        var testo: String
        var lista: [FarmaciaTrovata] = []
        var azione: String?
        if let comune = r.comune {
            let tutte = elenco.nelComune(comune, da: p)
            lista = Array(tutte.prefix(t.quante))
            if p != nil, let primo = tutte.first?.km {
                testo = riempi(t.comuneVicine, ["comune": comune, "totale": "\(tutte.count)", "n": "\(lista.count)",
                                                "distanza": distanza(primo), "tempo": tempo(primo, testi: t)])
            } else {
                testo = riempi(t.comune, ["comune": comune, "totale": "\(tutte.count)", "n": "\(lista.count)"])
                azione = "usaPosizione"
            }
        } else if let luogo = r.luogoScritto, !luogo.trimmingCharacters(in: .whitespaces).isEmpty, p == nil {
            testo = riempi(t.luogoNonTrovato, ["luogo": luogo])
            azione = "usaPosizione"
        } else if let p {
            let tutte = elenco.vicine(a: p, raggio: t.raggioKm)
            if let primo = tutte.first?.km {
                let aPiedi = tutte.filter { ($0.km ?? .infinity) <= t.aPiediKm }
                if r.aPiedi && !aPiedi.isEmpty {
                    lista = Array(aPiedi.prefix(t.quante))
                    testo = riempi(t.vicineAPiedi, ["totale": "\(aPiedi.count)", "distanza": distanza(primo), "tempo": tempo(primo, testi: t)])
                } else if r.aPiedi {
                    lista = Array(tutte.prefix(t.quante))
                    testo = riempi(t.lontaneAPiedi, ["distanza": distanza(primo), "n": "\(lista.count)"])
                } else {
                    lista = Array(tutte.prefix(t.quante))
                    testo = riempi(t.vicine, ["distanza": distanza(primo), "tempo": tempo(primo, testi: t), "n": "\(lista.count)"])
                }
            } else {
                testo = t.nessunaVicina
            }
        } else {
            testo = t.chiediLuogo
            azione = "usaPosizione"
        }
        var m = Messaggio(daUtente: false, testo: testo + "\n\n" + t.chiusura, fonte: t.fonte, azione: azione)
        m.farmacie = lista
        m.richiestaFarmacia = r
        if p != nil { m.nota = t.privacy }
        return m
    }
}

/// The person's position, asked only when they tap «Usa la mia posizione» (or already allowed it), used on the phone.
@MainActor
final class Posizione: NSObject, CLLocationManagerDelegate {
    static let shared = Posizione()

    private let manager = CLLocationManager()
    private var attesaPermesso: CheckedContinuation<Bool, Never>?
    private var attesaPunto: CheckedContinuation<CLLocationCoordinate2D?, Never>?

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var autorizzata: Bool { [.authorizedWhenInUse, .authorizedAlways].contains(manager.authorizationStatus) }

    /// The system's question, once; true if the person allows it.
    func chiediPermesso() async -> Bool {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: return true
        case .notDetermined:
            return await withCheckedContinuation { c in
                attesaPermesso = c
                manager.requestWhenInUseAuthorization()
            }
        default: return false
        }
    }

    /// One position, or nil (not allowed, or not found).
    func attuale() async -> CLLocationCoordinate2D? {
        guard autorizzata else { return nil }
        return await withCheckedContinuation { c in
            attesaPunto?.resume(returning: nil)
            attesaPunto = c
            manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let stato = manager.authorizationStatus
        Task { @MainActor in
            guard stato != .notDetermined, let attesa = self.attesaPermesso else { return }
            self.attesaPermesso = nil
            attesa.resume(returning: stato == .authorizedWhenInUse || stato == .authorizedAlways)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let punto = locations.last?.coordinate
        Task { @MainActor in
            self.attesaPunto?.resume(returning: punto)
            self.attesaPunto = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.attesaPunto?.resume(returning: nil)
            self.attesaPunto = nil
        }
    }
}
