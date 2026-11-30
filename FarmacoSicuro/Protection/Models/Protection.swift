import ActivityKit
import Observation
import UIKit
import UserNotifications

/// The protection as the app shows it: whether the screen reader is on, what it found, and what it needs.
@Observable
final class Protection {
    /// A made-up ad, checked by the real rules on stage.
    private static let simulatedAd = "Semaglutide originale senza ricetta, spedizione discreta. Ordina su WhatsApp: 89 €"
    /// Time to leave the app and watch the Dynamic Island.
    private static let simulationDelay = Duration.seconds(5)

    private(set) var isActive = ProtectionStore.isActive
    private(set) var alerts = ProtectionStore.alerts
    private(set) var threatsFlagged = ProtectionStore.threatsFlagged
    private(set) var isSimulating = false
    private(set) var notificationsAllowed = false
    private(set) var liveActivitiesAllowed = false

    var state: ProtectionState {
        if isSimulating { return .simulating }
        guard isActive else { return .off }
        return notificationsAllowed && liveActivitiesAllowed ? .on : .almostReady
    }

    /// How much of what the protection needs is in place, from 0 to 1.
    var readiness: Double {
        let met = ProtectionRequirement.allCases.filter(isMet)
        return Double(met.count) / Double(ProtectionRequirement.allCases.count)
    }

    var alertsToday: Int {
        alerts.count { Calendar.current.isDateInToday($0.date) }
    }

    func isMet(_ requirement: ProtectionRequirement) -> Bool {
        switch requirement {
        case .screen: isActive
        case .notifications: notificationsAllowed
        case .liveActivities: liveActivitiesAllowed
        }
    }

    /// Follows the screen reader for as long as the view is shown.
    func follow() async {
        refresh()
        for await _ in ProtectionStore.changes() {
            refresh()
        }
    }

    func checkPermissions() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        notificationsAllowed = status == .authorized || status == .provisional
        liveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    }

    /// Asks for notifications and shows the Live Activity, before the system asks to share the screen.
    func prepareToStart() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await ProtectionActivity.start()
        await checkPermissions()
    }

    func simulate() async {
        isSimulating = true
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Test Alert")
        await ProtectionActivity.start()
        try? await Task.sleep(for: Self.simulationDelay)

        let verdict = RulesEngine.shared.check(Self.simulatedAd)
        let status = ProtectionStatus(verdict) ?? .illegal
        ProtectionStore.record(ProtectionAlert(status: status, title: verdict.title, detail: verdict.explanation, host: nil))
        await ProtectionActivity.show(status, title: verdict.title, detail: verdict.explanation, alerting: true)

        UIApplication.shared.endBackgroundTask(backgroundTask)
        isSimulating = false
    }

    func delete(_ alert: ProtectionAlert) {
        ProtectionStore.remove(alert)
    }

    func markSafe(_ alert: ProtectionAlert) {
        ProtectionStore.markSafe(alert)
    }

    func clearAlerts() {
        ProtectionStore.clearAlerts()
    }

    private func refresh() {
        isActive = ProtectionStore.isActive
        alerts = ProtectionStore.alerts
        threatsFlagged = ProtectionStore.threatsFlagged
    }
}
