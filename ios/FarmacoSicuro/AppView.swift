import SwiftUI

struct AppView: View {
    @Bindable var delegate: AppDelegate

    @State private var isWelcomeShown = !ProtectionStore.hasSeenWelcome

    var body: some View {
        ProtectionView(threatToReport: $delegate.threatToReport)
            .sheet(isPresented: $isWelcomeShown, onDismiss: { ProtectionStore.hasSeenWelcome = true }) {
                WelcomeView()
            }
    }
}
