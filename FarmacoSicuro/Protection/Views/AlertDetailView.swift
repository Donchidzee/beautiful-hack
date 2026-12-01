import SwiftUI

/// One threat in full, with what to do next.
struct AlertDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let alert: ProtectionAlert
    let protection: Protection

    @State private var alertToMarkSafe: ProtectionAlert?
    @State private var isReportShown = false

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
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                LabeledContent("Seller", value: alert.seller ?? "Not shown")
                LabeledContent("When", value: alert.date.formatted(date: .abbreviated, time: .shortened))
            } footer: {
                Text(CareAdvice.text)
            }

            Section {
                if protection.isReported(alert) {
                    Label {
                        Text("Reported to AIFA")
                    } icon: {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                } else {
                    Button("Report to AIFA", systemImage: "exclamationmark.bubble") {
                        isReportShown = true
                    }
                }
            } footer: {
                Text("FarmacoSicuro fills in AIFA's official form for you.")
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
            protection.markSafe(alert)
            dismiss()
        }
        .sheet(isPresented: $isReportShown) {
            ReportView(alert: alert) {
                protection.markReported(alert)
            }
        }
    }
}
