import SwiftUI
import WidgetKit

/// The protection on the Lock Screen and in the banner on other iPhone models.
struct ProtectionBanner: View {
    let state: ProtectionAttributes.ContentState

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            StatusSymbol(status: state.status)
                .font(.title2)
                .frame(width: 44, height: 44)
                .background(state.status.tint.opacity(0.18), in: .circle)
            VStack(alignment: .leading, spacing: 4) {
                Text(state.status.title)
                    .font(.headline)
                Text(state.detail)
                    .font(.subheadline)
                if state.status.isWarning {
                    Text(CareAdvice.text)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding()
        .accessibilityElement(children: .combine)
    }
}
