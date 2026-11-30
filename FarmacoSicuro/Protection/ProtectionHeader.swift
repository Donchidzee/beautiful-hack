import SwiftUI

/// Whether the protection is on, at a glance.
struct ProtectionHeader: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isActive: Bool

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: isActive ? "shield.lefthalf.filled" : "shield.slash")
                .font(.system(size: 56))
                .foregroundStyle(isActive ? Color.accentColor : .secondary)
                .symbolEffect(.pulse, isActive: isActive && !reduceMotion)
                .contentTransition(.symbolEffect(.replace))
            Text(isActive ? "Protezione attiva" : "Protezione non attiva")
                .font(.title2.bold())
            Text(isActive ? ProtectionActivity.watchingDetail : "Attivala per controllare negozi e annunci mentre scorri, in ogni app.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}
