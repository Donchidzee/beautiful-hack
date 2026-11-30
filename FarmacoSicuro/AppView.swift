import SwiftUI

struct AppView: View {
    @State private var selectedTab = AppTab.protection

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(AppTab.protection.title, systemImage: AppTab.protection.symbolName, value: .protection) {
                ProtectionView()
            }
            Tab(AppTab.assistant.title, systemImage: AppTab.assistant.symbolName, value: .assistant) {
                AssistantView()
            }
            Tab(AppTab.journey.title, systemImage: AppTab.journey.symbolName, value: .journey) {
                JourneyView()
            }
        }
    }
}
