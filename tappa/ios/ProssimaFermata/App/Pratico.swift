import SwiftUI
import UserNotifications

/// «Il lato pratico»: the challenge's third point (documents, renewals, travel for whoever is treated far from home).
/// Only what to bring and what to ask: rules change by Region, so Tappa never promises a refund or a right,
/// it hands over the right questions. The renewal reminder stays on the phone (a local notification).
struct PraticoView: View {
    @Environment(\.dismiss) private var chiudi
    @AppStorage("pratico.scadenza") private var scadenzaSalvata: Double = 0
    @AppStorage("pratico.avviso") private var avvisoAttivo = false
    @State private var scadenza = Calendar.current.date(byAdding: .month, value: 6, to: .now) ?? .now
    @State private var messaggio: String?

    private let portare = [
        "L'elenco dei farmaci che prendi, anche integratori",
        "Gli ultimi esami, i referti e le lettere di dimissione",
        "La tessera sanitaria e, se ce l'hai, il codice di esenzione",
        "Il piano terapeutico, se un farmaco lo richiede",
    ]
    private let lontano = [
        "Per curarmi in un'altra regione mi serve la prescrizione del mio medico?",
        "La mia Regione o la mia ASL rimborsa viaggio e alloggio per queste cure?",
        "Vicino all'ospedale ci sono case di accoglienza per pazienti e familiari?",
        "Alcuni controlli posso farli vicino a casa?",
        "Chi chiamo se ho un dubbio quando sono tornato a casa?",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 12) {
                        MascotteView(umore: .viaggio).frame(width: 64, height: 64)
                        Text("Curarsi è anche carte, scadenze e viaggi. Ti aiuto a non dimenticare niente.")
                            .font(.title3).fixedSize(horizontal: false, vertical: true)
                    }
                    Scheda {
                        Label("Da portare alla visita", systemImage: "folder.fill").font(.headline)
                        ForEach(portare, id: \.self) { Label($0, systemImage: "checkmark.circle").fixedSize(horizontal: false, vertical: true) }
                    }
                    Scheda {
                        Label("Rinnovi", systemImage: "calendar.badge.clock").font(.headline)
                        Text("Il piano terapeutico di alcuni farmaci e certe esenzioni dal ticket scadono. Scrivi la data che trovi sul foglio: ti avviso un mese prima.")
                            .fixedSize(horizontal: false, vertical: true)
                        DatePicker("Scade il", selection: $scadenza, in: Date.now..., displayedComponents: .date)
                            .environment(\.locale, Locale(identifier: "it_IT"))
                        Toggle("Avvisami 30 giorni prima", isOn: Binding(get: { avvisoAttivo }, set: { attiva in
                            Task { await imposta(attiva) }
                        }))
                        .tint(.tappaCorpo)
                        if let messaggio { Text(messaggio).font(.footnote).foregroundStyle(.secondary) }
                    }
                    Scheda {
                        Label("Se ti curi lontano da casa", systemImage: "car.fill").font(.headline)
                        Text("Le regole cambiano da Regione a Regione: ecco cosa chiedere al tuo medico, alla tua ASL o al centro.")
                            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        ForEach(lontano, id: \.self) { Label($0, systemImage: "questionmark.bubble").fixedSize(horizontal: false, vertical: true) }
                    }
                    ShareLink(item: (["Da portare alla visita:"] + portare.map { "• \($0)" } + ["", "Domande:"] + lontano.map { "• \($0)" }).joined(separator: "\n")) {
                        Label("Condividi la lista", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent).tint(.tappaCorpo)
                    Avvertenza()
                }
                .padding()
            }
            .navigationTitle("Il lato pratico")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Chiudi") { chiudi() } } }
            .onAppear { if scadenzaSalvata > 0 { scadenza = Date(timeIntervalSince1970: scadenzaSalvata) } }
        }
    }

    private func imposta(_ attiva: Bool) async {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: ["tappa.rinnovo"])
        guard attiva else { avvisoAttivo = false; messaggio = nil; return }
        let permesso = (try? await centro.requestAuthorization(options: [.alert, .sound])) ?? false
        guard permesso else { avvisoAttivo = false; messaggio = "Le notifiche sono spente: puoi accenderle nelle Impostazioni."; return }
        let quando = Calendar.current.date(byAdding: .day, value: -30, to: scadenza) ?? scadenza
        var giorno = Calendar.current.dateComponents([.year, .month, .day], from: max(quando, Date.now.addingTimeInterval(60)))
        giorno.hour = 9
        let contenuto = UNMutableNotificationContent()
        contenuto.title = "Tappa: un rinnovo si avvicina"
        contenuto.body = "Tra un mese scade il foglio che mi hai indicato. Chiedi al tuo medico come rinnovarlo."
        contenuto.sound = .default
        try? await centro.add(UNNotificationRequest(identifier: "tappa.rinnovo", content: contenuto,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: giorno, repeats: false)))
        scadenzaSalvata = scadenza.timeIntervalSince1970
        avvisoAttivo = true
        messaggio = "Ti avviso il \(Calendar.current.date(from: giorno)?.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "it_IT"))) ?? "")."
    }
}
