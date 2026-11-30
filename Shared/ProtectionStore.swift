import Foundation
import notify

/// The protection state, shared between the app and the screen reader through the app group.
nonisolated enum ProtectionStore {
    static let appGroup = "group.com.lorenzomatrullo.FarmacoSicuro"

    private static let didChange = "com.lorenzomatrullo.FarmacoSicuro.protectionDidChange"
    private static let activeKey = "isActive"
    private static let alertsKey = "alerts"
    private static let flaggedKey = "threatsFlagged"
    private static let safeHostsKey = "safeHosts"
    private static let maxAlerts = 30

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    static var isActive: Bool {
        get { defaults.bool(forKey: activeKey) }
        set {
            defaults.set(newValue, forKey: activeKey)
            notify_post(didChange)
        }
    }

    static var alerts: [ProtectionAlert] {
        guard let data = defaults.data(forKey: alertsKey) else { return [] }
        return (try? JSONDecoder().decode([ProtectionAlert].self, from: data)) ?? []
    }

    /// Every threat flagged so far: clearing the alerts doesn't reset it.
    static var threatsFlagged: Int {
        defaults.integer(forKey: flaggedKey)
    }

    static func record(_ alert: ProtectionAlert) {
        defaults.set(threatsFlagged + 1, forKey: flaggedKey)
        save(Array(([alert] + alerts).prefix(maxAlerts)))
    }

    static func remove(_ alert: ProtectionAlert) {
        save(alerts.filter { $0.id != alert.id })
    }

    /// A threat flagged by mistake: it leaves the history and the count, and its site isn't flagged again.
    static func markSafe(_ alert: ProtectionAlert) {
        if let host = alert.host {
            defaults.set((safeHosts.union([host])).sorted(), forKey: safeHostsKey)
        }
        defaults.set(max(threatsFlagged - 1, 0), forKey: flaggedKey)
        remove(alert)
    }

    static func isMarkedSafe(_ host: String?) -> Bool {
        host.map(safeHosts.contains) ?? false
    }

    private static var safeHosts: Set<String> {
        Set(defaults.stringArray(forKey: safeHostsKey) ?? [])
    }

    static func clearAlerts() {
        save([])
    }

    /// Yields whenever the app or the screen reader changes the state, in either process.
    static func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            var token: Int32 = 0
            notify_register_dispatch(didChange, &token, .main) { _ in
                continuation.yield()
            }
            let registered = token
            continuation.onTermination = { _ in notify_cancel(registered) }
        }
    }

    private static func save(_ alerts: [ProtectionAlert]) {
        defaults.set(try? JSONEncoder().encode(alerts), forKey: alertsKey)
        notify_post(didChange)
    }
}
