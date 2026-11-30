import SwiftUI

struct AlertRow: View {
    let alert: ProtectionAlert

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: alert.status.symbolName)
                .font(.title3)
                .foregroundStyle(alert.status.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(alert.status.title)
                    .font(.headline)
                Text(alert.detail)
                    .font(.subheadline)
                Text(source)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var source: String {
        let time = alert.date.formatted(.relative(presentation: .named).locale(Locale(identifier: "it_IT")))
        return alert.host.map { "\($0) · \(time)" } ?? time
    }
}
