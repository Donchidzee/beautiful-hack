import ActivityKit
import Foundation
import Observation

/// The protection as the app shows it: whether the screen reader is on, what it found, and what it needs.
@Observable
final class Protection {
    /// How many threats the home screen lists before Show All.
    private static let recentCount = 3

    private(set) var isActive = ProtectionStore.isActive
    /// Every threat the screen reader saved, newest first.
    private(set) var alerts = ProtectionStore.threats(ProtectionAlert.init)
    private(set) var threatsFlagged = ProtectionStore.threatsFlagged
    /// The warning shows in the Dynamic Island, so Live Activities must be on.
    private(set) var liveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
    /// Blocking illegal sites needs Screen Time.
    private(set) var screenTimeAllowed = SiteBlocker.isAllowed

    var state: ProtectionState {
        isActive ? .on : .off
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
        case .liveActivities: liveActivitiesAllowed
        case .screenTime: screenTimeAllowed
        }
    }

    /// Follows the screen reader for as long as the view is shown.
    func follow() async {
        refresh()
        for await _ in ProtectionStore.changes() {
            refresh()
        }
    }

    func checkPermissions() {
        liveActivitiesAllowed = ActivityAuthorizationInfo().areActivitiesEnabled
        screenTimeAllowed = SiteBlocker.isAllowed
    }

    /// Asks for Screen Time and starts the quiet shield in the Dynamic Island, before the system asks to share the screen.
    func prepareToStart() async {
        if !SiteBlocker.isAllowed { await SiteBlocker.requestPermission() }
        if SiteBlocker.isAllowed { await ContentFilter.enable() }
        await ProtectionActivity.start()
        checkPermissions()
    }

    /// Brings the shield back to the Dynamic Island when protection is on but its Live Activity isn't running.
    func resumeShield() async {
        guard isActive else { return }
        await ProtectionActivity.start()
    }

    /// A threat just saved, read fresh for its AIFA report.
    func alert(_ id: UUID) -> ProtectionAlert? {
        refresh()
        return alerts.first { $0.id == id }
    }

    /// Takes a threat off the history, which unblocks its site.
    func delete(_ alert: ProtectionAlert) {
        ProtectionStore.delete(alert.id)
        SiteBlocker.update()
        refresh()
    }

    /// Takes a threat flagged by mistake off the history.
    func markSafe(_ alert: ProtectionAlert) {
        delete(alert)
    }

    /// Asks the history, not the alert: a detail screen keeps the alert it opened with.
    func isReported(_ alert: ProtectionAlert) -> Bool {
        alerts.first { $0.id == alert.id }?.isReported ?? alert.isReported
    }

    func markReported(_ alert: ProtectionAlert) {
        ProtectionStore.markReported(alert.id)
        refresh()
    }

    func clearAlerts() {
        ProtectionStore.deleteAllThreats()
        SiteBlocker.update()
        refresh()
    }

    /// Also reapplies the blocks: the screen reader may not be allowed to, the app always is.
    private func refresh() {
        SiteBlocker.update()
        isActive = ProtectionStore.isActive
        threatsFlagged = ProtectionStore.threatsFlagged
        alerts = ProtectionStore.threats(ProtectionAlert.init)
    }
}
