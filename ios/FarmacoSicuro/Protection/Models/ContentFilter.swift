import NetworkExtension
import os

/// Turns on the content filter that blocks illegal sites before they load, in any browser.
/// iOS lets it run on a personal iPhone once Screen Time is allowed.
enum ContentFilter {
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "ContentFilter")

    static func enable() async {
        let manager = NEFilterManager.shared()
        do {
            try await manager.loadFromPreferences()
            if manager.providerConfiguration == nil {
                let configuration = NEFilterProviderConfiguration()
                configuration.filterBrowsers = true
                configuration.filterSockets = true
                manager.providerConfiguration = configuration
            }
            manager.localizedDescription = "FarmacoSicuro"
            manager.isEnabled = true
            try await manager.saveToPreferences()
            log.info("Content filter on")
        } catch {
            log.error("Content filter not turned on: \(error.localizedDescription, privacy: .public)")
        }
    }
}
