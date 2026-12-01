import SwiftUI

struct AppView: View {
    @State private var isWelcomeShown = !ProtectionStore.hasSeenWelcome

    var body: some View {
        ProtectionView()
            .sheet(isPresented: $isWelcomeShown, onDismiss: { ProtectionStore.hasSeenWelcome = true }) {
                WelcomeView()
            }
    }
}
