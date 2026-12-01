import Foundation

/// What the onboarding learns, kept only on this phone (UserDefaults): no account, no server, never sent anywhere.
/// Only what the app needs: who it is for, the illness's name as the doctor says it, the region, how far, text size.
struct Profilo: Codable, Equatable {
    var perChi = 0
    var malattia: String?
    var malattiaInglese: String?
    var regione: String?
    var distanza = 1
    var testoGrande = false
    var completato = false

    /// 0: within 100 km, 1: within 300 km, 2: anywhere in Italy, 3: abroad too.
    var limiteKm: Int? { distanza == 0 ? 100 : (distanza == 1 ? 300 : nil) }
    var soloItalia: Bool { distanza <= 2 }
}

@MainActor
final class ProfiloStore: ObservableObject {
    @Published private(set) var profilo: Profilo
    private static let chiave = "profilo.v1"

    init() {
        let d = UserDefaults.standard
        if d.bool(forKey: "rifaiOnboarding") { d.removeObject(forKey: Self.chiave) }
        if let dati = d.data(forKey: Self.chiave), let salvato = try? JSONDecoder().decode(Profilo.self, from: dati) {
            profilo = salvato
        } else {
            profilo = Profilo()
        }
    }

    func salva(_ nuovo: Profilo) {
        profilo = nuovo
        if let dati = try? JSONEncoder().encode(nuovo) { UserDefaults.standard.set(dati, forKey: Self.chiave) }
    }

    func rifai() { salva(Profilo()) }
}
