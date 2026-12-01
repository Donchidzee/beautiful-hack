import FamilyControls
import Foundation
import ManagedSettings
import os

/// Blocks illegal sites twice: Screen Time shows the system's restricted page when a page loads,
/// and the content filter drops every later request to the site, in any browser or app.
nonisolated enum SiteBlocker {
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "SiteBlocker")

    /// Its own store, so FarmacoSicuro never touches restrictions set anywhere else.
    private static var store: ManagedSettingsStore {
        ManagedSettingsStore(named: ManagedSettingsStore.Name("illegalSites"))
    }

    /// Whether the person let FarmacoSicuro use Screen Time.
    static var isAllowed: Bool {
        AuthorizationCenter.shared.authorizationStatus == .approved
    }

    /// Asks once for Screen Time, for this iPhone's own user.
    static func requestPermission() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        } catch {
            log.error("Screen Time not allowed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Blocks every illegal site in the history. Taking a threat off the history unblocks its site.
    static func update() {
        let sites = Set(ProtectionStore.threats(\.illegalSite))
        BlockList.write(sites)
        store.webContent.blockedByFilter = sites.isEmpty ? nil : .specific(Set(sites.map(WebDomain.init(domain:))))
        log.info("Blocking \(sites.count) sites, Screen Time \(isAllowed ? "allowed" : "not allowed", privacy: .public)")
    }
}
