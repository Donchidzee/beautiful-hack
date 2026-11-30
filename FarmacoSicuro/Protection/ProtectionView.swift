import ReplayKit
import SwiftUI

struct ProtectionView: View {
    @State private var protection = Protection()
    @State private var picker = RPSystemBroadcastPickerView()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ProtectionHeader(isActive: protection.isActive)
                    Button(protection.isActive ? "Disattiva la protezione" : "Attiva la protezione", action: toggle)
                        .buttonStyle(.glassProminent)
                        .controlSize(.large)
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                }
                alertsSection
                Section("Come funziona") {
                    Label("Legge lo schermo sul tuo iPhone, in ogni app: niente lascia il telefono.", systemImage: "iphone")
                    Label("Controlla negozi e annunci con gli elenchi ufficiali di AIFA e del Ministero della Salute.", systemImage: "checklist")
                    Label("Se trova un venditore illegale, ti avvisa nella Dynamic Island prima che compri.", systemImage: "exclamationmark.shield")
                }
                Section {
                    Button("Prova una simulazione", systemImage: "play.circle") {
                        Task { await protection.simulate() }
                    }
                    .disabled(protection.isSimulating)
                } footer: {
                    Text("Tra 5 secondi arriva un avviso per un annuncio inventato: esci dall'app per vederlo nella Dynamic Island.")
                }
            }
            .navigationTitle("Protezione")
            .toolbar {
                if !protection.alerts.isEmpty {
                    Button("Cancella gli avvisi", systemImage: "trash", action: protection.clearAlerts)
                }
            }
            .background {
                BroadcastPicker(picker: picker)
                    .frame(width: 1, height: 1)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
            .task { await protection.follow() }
        }
    }

    @ViewBuilder
    private var alertsSection: some View {
        Section {
            if protection.alerts.isEmpty {
                ContentUnavailableView(
                    "Nessun avviso",
                    systemImage: "checkmark.shield",
                    description: Text("Quando la protezione trova un venditore sospetto, l'avviso compare qui.")
                )
            } else {
                ForEach(protection.alerts) { alert in
                    AlertRow(alert: alert)
                }
            }
        } header: {
            Text("Avvisi")
        } footer: {
            if protection.alerts.contains(where: \.status.isWarning) {
                Text(CareAdvice.text)
            }
        }
    }

    private func toggle() {
        Task {
            if !protection.isActive {
                await protection.prepareToStart()
            }
            picker.open()
        }
    }
}

#Preview {
    ProtectionView()
}
