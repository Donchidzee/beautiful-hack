import SwiftUI

struct AppView: View {
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    private var isWelcomeShown: Binding<Bool> {
        Binding {
            !hasSeenWelcome
        } set: { isShown in
            hasSeenWelcome = !isShown
        }
    }

    var body: some View {
        ProtectionView()
            .sheet(isPresented: isWelcomeShown) {
                WelcomeView()
            }
    }
}
