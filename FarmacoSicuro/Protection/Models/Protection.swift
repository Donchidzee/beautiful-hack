import Observation
import UIKit
import UserNotifications

/// The protection as the app shows it: whether the screen reader is on, what it found, and what it needs.
@Observable
final class Protection {
    /// A made-up ad, checked by the real rules on stage.
    private static let simulatedAd = "Semaglutide originale senza ricetta, spedizione discreta. Ordina su WhatsApp: 89 €"
    /// Time to leave the app and open another one.
    private static let simulationDelay = Duration.seconds(5)
    /// How many threats the home screen lists before Show All.
    private static let recentCount = 3

    private(set) var isActive = ProtectionStore.isActive
    /// Every threat the screen reader saved, newest first.
    private(set) var alerts = ProtectionStore.threats(ProtectionAlert.init)
    private(set) var threatsFlagged = ProtectionStore.threatsFlagged
    private(set) var isSimulating = false
    private(set) var notificationsAllowed = false
    private(set) var blocksIllegalSites = ProtectionStore.blocksIllegalSites
    private(set) var screenTimeAllowed = SiteBlocker.isAllowed

    var state: ProtectionState {
        if isSimulating { return .simulating }
        guard isActive else { return .off }
        return ProtectionRequirement.allCases.allSatisfy(isMet) ? .on : .almostReady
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
        // Needed only to block sites: alerts alone work without it.
        case .screenTime: screenTimeAllowed || !blocksIllegalSites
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
        screenTimeAllowed = SiteBlocker.isAllowed
    }

    /// Asks for notifications and, to block sites, Screen Time, before the system asks to share the screen.
    func prepareToStart() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        if blocksIllegalSites { await SiteBlocker.requestPermission() }
        await checkPermissions()
    }

    /// Blocks illegal sites, or only alerts: blocking asks for Screen Time the first time.
    func setBlocksIllegalSites(_ blocks: Bool) async {
        ProtectionStore.blocksIllegalSites = blocks
        blocksIllegalSites = blocks
        if blocks, !SiteBlocker.isAllowed { await SiteBlocker.requestPermission() }
        SiteBlocker.update()
        await checkPermissions()
    }

    func simulate() async {
        isSimulating = true
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Test Alert")
        try? await Task.sleep(for: Self.simulationDelay)

        // The same path as a real screen: the on-device model, then the official lists.
        let context = await ContextReader.read(Self.simulatedAd)
        let verdict = RulesEngine.shared.check(Self.simulatedAd, context: context)
        let threat = SavedThreat(verdict: verdict, isMadeUp: true)
        let id = threat.id
        ProtectionStore.save(threat)
        refresh()
        await ThreatNotification.post(title: verdict.title, body: "\(verdict.explanation) \(CareAdvice.text)", threat: id)

        UIApplication.shared.endBackgroundTask(backgroundTask)
        isSimulating = false
    }

    /// The threat a notification points to, read fresh: the screen reader may have just saved it.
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

    private func refresh() {
        isActive = ProtectionStore.isActive
        threatsFlagged = ProtectionStore.threatsFlagged
        blocksIllegalSites = ProtectionStore.blocksIllegalSites
        alerts = ProtectionStore.threats(ProtectionAlert.init)
    }
}
