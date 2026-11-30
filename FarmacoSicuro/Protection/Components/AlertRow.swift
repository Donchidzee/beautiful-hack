import SwiftUI

/// A threat in the history: what was found, where, and when.
struct AlertRow: View {
    let alert: ProtectionAlert

    var body: some View {
        LabeledContent {
            Text(alert.date, format: .relative(presentation: .numeric, unitsStyle: .abbreviated))
        } label: {
            Label {
                Text(alert.title)
                Text(alert.host ?? "Ad")
            } icon: {
                Image(systemName: alert.status.symbolName)
                    .foregroundStyle(alert.status.tint)
            }
        }
    }
}
