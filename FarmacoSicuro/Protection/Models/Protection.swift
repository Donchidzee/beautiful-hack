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
    /// How many threats the home screen lists before Show All.
    private static let recentCount = 3

    private(set) var isActive = ProtectionStore.isActive
    /// A mock history for now: threats aren't saved yet.
    private(set) var alerts = ProtectionAlert.samples
    private(set) var threatsFlagged = ProtectionStore.threatsFlagged
    private(set) var isSimulating = false
    /// Reported in this session: the mock history isn't saved yet.
    private(set) var reportedAlertIDs: Set<UUID> = []
    private(set) var notificationsAllowed = false
    private(set) var liveActivitiesAllowed = false

    var state: ProtectionState {
        if isSimulating { return .simulating }
        guard isActive else { return .off }
        return notificationsAllowed && liveActivitiesAllowed ? .on : .almostReady
    }

    /// How much of what the protection needs is in place, from 0 to 1: empty while it's off.
    var readiness: Double {
        guard isActive else { return 0 }
        let met = ProtectionRequirement.allCases.filter(isMet)
        return Double(met.count) / Double(ProtectionRequirement.allCases.count)
    }

    var recentAlerts: [ProtectionAlert] {
        Array(alerts.prefix(Self.recentCount))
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
        let alert = ProtectionAlert(verdict: verdict, isMadeUp: true)
        alerts.insert(alert, at: 0)
        ProtectionStore.recordThreat()
        await ProtectionActivity.show(alert.status, title: alert.title, detail: alert.detail, alerting: true)

        UIApplication.shared.endBackgroundTask(backgroundTask)
        isSimulating = false
    }

    func delete(_ alert: ProtectionAlert) {
        alerts.removeAll { $0.id == alert.id }
    }

    /// Takes a threat flagged by mistake off the history.
    func markSafe(_ alert: ProtectionAlert) {
        delete(alert)
    }

    func isReported(_ alert: ProtectionAlert) -> Bool {
        reportedAlertIDs.contains(alert.id)
    }

    func markReported(_ alert: ProtectionAlert) {
        reportedAlertIDs.insert(alert.id)
    }

    func clearAlerts() {
        alerts.removeAll()
    }

    private func refresh() {
        isActive = ProtectionStore.isActive
        threatsFlagged = ProtectionStore.threatsFlagged
    }
}
