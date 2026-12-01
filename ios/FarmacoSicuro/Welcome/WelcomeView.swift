import SwiftUI

/// What FarmacoSicuro does, on first launch and from Protezione.
struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss

    @ScaledMetric(relativeTo: .largeTitle) private var symbolSize = 64

    var body: some View {
        VStack(spacing: 40) {
            VStack(spacing: 12) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: symbolSize))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("FarmacoSicuro")
                    .font(.largeTitle.bold())
                Text("Warns you before you buy medicine from an illegal seller.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 48)

            VStack(alignment: .leading, spacing: 28) {
                WelcomeRow(
                    symbolName: "iphone",
                    title: "Sees What You See",
                    detail: "Reads shops and ads on screen, in any app. Nothing leaves your iPhone."
                )
                WelcomeRow(
                    symbolName: "checkmark.shield",
                    title: "Checks the Official Lists",
                    detail: "Compares every seller with the lists from AIFA and the Italian Ministry of Health."
                )
                WelcomeRow(
                    symbolName: "exclamationmark.bubble",
                    title: "Warns You in Time",
                    detail: "If a seller isn't on the Ministry's list, you're warned and the site is blocked, in any browser."
                )
            }

            Spacer()

            PrimaryButton(title: "Continue") {
                dismiss()
            }
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 16)
    }
}

#Preview {
    WelcomeView()
}
