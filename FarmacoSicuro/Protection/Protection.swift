import Observation
import UIKit
import UserNotifications

/// The protection as the app shows it: whether the screen reader is on, and what it found.
@Observable
final class Protection {
    /// A made-up ad, checked by the real rules on stage.
    private static let simulatedAd = "Semaglutide originale senza ricetta, spedizione discreta. Ordina su WhatsApp: 89 €"
    /// Time to leave the app and watch the Dynamic Island.
    private static let simulationDelay = Duration.seconds(5)

    private(set) var isActive = ProtectionStore.isActive
    private(set) var alerts = ProtectionStore.alerts
    private(set) var isSimulating = false

    /// Follows the screen reader for as long as the view is shown.
    func follow() async {
        refresh()
        for await _ in ProtectionStore.changes() {
            refresh()
        }
    }

    /// Asks for notifications and shows the Live Activity, before the system asks to share the screen.
    func prepareToStart() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await ProtectionActivity.start()
    }

    func simulate() async {
        isSimulating = true
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Simulazione")
        await ProtectionActivity.start()
        try? await Task.sleep(for: Self.simulationDelay)

        let verdict = RulesEngine.shared.check(Self.simulatedAd)
        let status = ProtectionStatus(verdict) ?? .illegal
        ProtectionStore.record(ProtectionAlert(status: status, detail: verdict.explanation, host: nil))
        await ProtectionActivity.show(status, detail: verdict.explanation, alerting: true)

        UIApplication.shared.endBackgroundTask(backgroundTask)
        isSimulating = false
    }

    func clearAlerts() {
        ProtectionStore.clearAlerts()
    }

    private func refresh() {
        isActive = ProtectionStore.isActive
        alerts = ProtectionStore.alerts
    }
}
