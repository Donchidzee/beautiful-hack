import SwiftUI

/// One threat in full, with what to do next.
struct AlertDetailView: View {
    private static let reportPage = URL(string: "https://www.aifa.gov.it/it/web/guest/contrasto-al-crimine-farmaceutico")

    @Environment(\.dismiss) private var dismiss

    let alert: ProtectionAlert
    let markSafe: (ProtectionAlert) -> Void

    @State private var alertToMarkSafe: ProtectionAlert?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label(alert.status.shortTitle, systemImage: alert.status.symbolName)
                        .font(.headline)
                        .foregroundStyle(alert.status.tint)
                    Text(alert.title)
                        .font(.largeTitle.bold())
                    Text(alert.detail)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                LabeledContent("Where", value: alert.host ?? "Ad")
                LabeledContent("When", value: alert.date.formatted(date: .abbreviated, time: .shortened))
            } footer: {
                Text(CareAdvice.text)
            }

            if let reportPage = Self.reportPage {
                Section {
                    Link("Report to AIFA", destination: reportPage)
                }
            }

            Section {
                Button("Mark as Safe", systemImage: "checkmark.shield") {
                    alertToMarkSafe = alert
                }
            } footer: {
                Text("Use this if FarmacoSicuro flagged a safe site by mistake.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationBarTitleDisplayMode(.inline)
        .markSafeConfirmation(for: $alertToMarkSafe) { alert in
            markSafe(alert)
            dismiss()
        }
    }
}
