import SwiftUI
import UserNotifications

/// «Il lato pratico» (challenge point 3: documents, renewals, travel). Three tiles, each opens one short page.
/// Questions and checklists only: rules change by Region, so Tappa never promises a refund or a right.
struct PraticoView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                NavigationLink { DaPortare() } label: { Tessera(icona: "checklist", titolo: "Da portare alla visita", sotto: "Quattro cose da non dimenticare") }.entrata(0)
                NavigationLink { Rinnovi() } label: { Tessera(icona: "calendar.badge.clock", titolo: "Rinnovi", sotto: "Ti avviso un mese prima della scadenza") }.entrata(1)
                NavigationLink { LontanoDaCasa() } label: { Tessera(icona: "car.fill", titolo: "Se ti curi lontano da casa", sotto: "Cosa chiedere prima di partire") }.entrata(2)
            }
            .buttonStyle(PressioneCalma())
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Il lato pratico")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DaPortare: View {
    @AppStorage("pratico.spuntati") private var spuntati = ""
    private let cose = ["L'elenco dei farmaci che prendi, anche integratori", "Gli ultimi esami, i referti e le lettere di dimissione",
                        "La tessera sanitaria e, se ce l'hai, il codice di esenzione", "Il piano terapeutico, se un farmaco lo richiede"]
    var body: some View {
        List {
            ForEach(Array(cose.enumerated()), id: \.offset) { i, cosa in
                let fatto = spuntati.split(separator: ",").contains(Substring(String(i)))
                Button {
                    var s = Set(spuntati.split(separator: ",").map(String.init))
                    if fatto { s.remove(String(i)) } else { s.insert(String(i)) }
                    spuntati = s.sorted().joined(separator: ",")
                } label: {
                    Label(cosa, systemImage: fatto ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(fatto ? Color.tappaCorpo : .primary).frame(minHeight: 44)
                        .contentTransition(.symbolEffect(.replace))
                        .animation(.easeInOut(duration: 0.35), value: fatto)
                }
                .sensoryFeedback(.selection, trigger: fatto)
            }
        }
        .navigationTitle("Da portare").navigationBarTitleDisplayMode(.inline)
    }
}

private struct Rinnovi: View {
    @AppStorage("pratico.scadenza") private var scadenzaSalvata: Double = 0
    @AppStorage("pratico.avviso") private var avvisoAttivo = false
    @State private var scadenza = Calendar.current.date(byAdding: .month, value: 6, to: .now) ?? .now
    @State private var messaggio: String?

    var body: some View {
        Form {
            Section {
                Text("Il piano terapeutico di alcuni farmaci e certe esenzioni dal ticket scadono. Scrivi la data che trovi sul foglio.")
            }
            Section {
                DatePicker("Scade il", selection: $scadenza, in: Date.now..., displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "it_IT"))
                Toggle("Avvisami un mese prima", isOn: Binding(get: { avvisoAttivo }, set: { a in Task { await imposta(a) } }))
                    .tint(.tappaCorpo)
            } footer: { if let messaggio { Text(messaggio) } }
        }
        .navigationTitle("Rinnovi").navigationBarTitleDisplayMode(.inline)
        .onAppear { if scadenzaSalvata > 0 { scadenza = Date(timeIntervalSince1970: scadenzaSalvata) } }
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

private struct LontanoDaCasa: View {
    private let domande = ["Mi serve la prescrizione del mio medico per curarmi in un'altra regione?",
                           "La mia Regione o la mia ASL rimborsa viaggio e alloggio?",
                           "Vicino all'ospedale ci sono case di accoglienza per pazienti e familiari?",
                           "Alcuni controlli posso farli vicino a casa?"]
    var body: some View {
        List {
            Section {
                ForEach(domande, id: \.self) { Label($0, systemImage: "questionmark.bubble").frame(minHeight: 44) }
            } footer: { Text("Le regole cambiano da Regione a Regione: chiedi al tuo medico, alla tua ASL o al centro.") }
            Section {
                ShareLink(item: domande.map { "• \($0)" }.joined(separator: "\n")) { Label("Condividi le domande", systemImage: "square.and.arrow.up") }
            }
        }
        .navigationTitle("Lontano da casa").navigationBarTitleDisplayMode(.inline)
    }
}
