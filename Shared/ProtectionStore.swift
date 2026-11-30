import Foundation
import notify

/// The protection state, shared between the app and the screen reader through the app group.
nonisolated enum ProtectionStore {
    static let appGroup = "group.com.lorenzomatrullo.FarmacoSicuro"

    private static let didChange = "com.lorenzomatrullo.FarmacoSicuro.protectionDidChange"
    private static let activeKey = "isActive"
    private static let alertsKey = "alerts"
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

    static func record(_ alert: ProtectionAlert) {
        save(Array(([alert] + alerts).prefix(maxAlerts)))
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
