import SwiftUI

/// How a new medicine reaches people in Italy, and why the legal channel is worth the wait.
struct JourneyView: View {
    private static let sources = [
        ("EFPIA Patients W.A.I.T. Indicator 2025", URL(string: "https://www.efpia.eu/media/mnfdwzax/efpia-patients-wait-indicator-2025.pdf")!),
        ("AIFA: contrasto al crimine farmaceutico", URL(string: "https://www.aifa.gov.it/it/web/guest/contrasto-al-crimine-farmaceutico")!),
        ("Ministero della Salute: vendita online di farmaci", URL(string: "https://www.salute.gov.it/new/it/tema/farmacie/autorizzazione-alla-vendita-line/")!),
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("393 giorni")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(.tint)
                        Text("In Italia servono in media 393 giorni perché un farmaco innovativo approvato in Europa sia davvero disponibile.")
                        Text("EFPIA Patients W.A.I.T. Indicator 2025")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                    .accessibilityElement(children: .combine)
                }
                Section("Dalla ricerca alla farmacia") {
                    ForEach(JourneyStep.all) { step in
                        JourneyStepRow(step: step)
                    }
                }
                Section {
                    Text("Un farmaco venduto online prima che arrivi in Italia, o senza ricetta, viene da un canale illegale e può essere falso o pericoloso. Il canale legale è la farmacia, con la ricetta del medico quando serve.")
                } header: {
                    Text("Perché aspettare")
                } footer: {
                    Text(CareAdvice.text)
                }
                Section("Fonti") {
                    ForEach(Self.sources, id: \.0) { title, url in
                        Link(title, destination: url)
                    }
                }
            }
            .navigationTitle("Percorso")
        }
    }
}

#Preview {
    JourneyView()
}
