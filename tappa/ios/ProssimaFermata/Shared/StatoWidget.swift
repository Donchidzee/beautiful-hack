import Foundation

/// What the home-screen widget shows: the last «Dove si studia» the app computed, kept on the phone in the App Group
/// shared by the app and the widget. Nothing else is stored, nothing is sent; the widget never uses the network.
struct StatoWidget: Codable, Equatable {
    let malattia: String
    /// 0 none, 1 world, 2 Europe, 3 Italy, 4 near the person: the same scale as the home.
    let livello: Int
    let titolo: String
    let frase: String
    let aggiornato: Date

    static let gruppo = "group.it.prossimafermata.proto"
    private static let chiave = "widget.doveSiStudia"

    static func carica() -> StatoWidget? {
        guard let dati = UserDefaults(suiteName: gruppo)?.data(forKey: chiave) else { return nil }
        return try? JSONDecoder().decode(StatoWidget.self, from: dati)
    }

    func salva() {
        guard let dati = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: StatoWidget.gruppo)?.set(dati, forKey: StatoWidget.chiave)
    }

    /// The example shown in the guide's preview and in the widget gallery.
    static let esempio = StatoWidget(malattia: "sclerosi multipla", livello: 3, titolo: Contenuti.shared.doveSiStudia.titoli[3],
                                     frase: "Ci sono studi aperti in Italia: Milano, Roma.", aggiornato: .now)

    var dataLeggibile: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = "d MMMM"
        return Contenuti.shared.widget.aggiornato.replacingOccurrences(of: "{data}", with: f.string(from: aggiornato))
    }
}
