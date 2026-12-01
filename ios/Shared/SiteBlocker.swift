import FamilyControls
import ManagedSettings

/// Blocks illegal sites with Screen Time: Safari shows the system's restricted page instead of the shop.
nonisolated enum SiteBlocker {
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
        try? await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }

    /// Blocks every illegal site in the history, or none when the person chose alerts only.
    /// Taking a threat off the history unblocks its site.
    static func update() {
        let sites = ProtectionStore.blocksIllegalSites ? Set(ProtectionStore.threats(\.illegalSite)) : []
        store.webContent.blockedByFilter = sites.isEmpty
            ? nil
            : .specific(Set(sites.map(WebDomain.init(domain:))))
    }
}
