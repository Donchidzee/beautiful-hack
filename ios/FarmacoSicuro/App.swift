import SwiftUI

@main
struct FarmacoSicuroApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            AppView(delegate: delegate)
        }
    }
}
