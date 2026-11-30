import ActivityKit
import Foundation

/// The Live Activity that shows the protection in the Dynamic Island and on the Lock Screen.
nonisolated enum ProtectionActivity {
    static let watchingDetail = "Controlla negozi e annunci mentre scorri."

    /// Shows the protection as watching, starting the Live Activity if none is running.
    static func start() async {
        guard Activity<ProtectionAttributes>.activities.contains(where: { $0.activityState == .active }) else {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            _ = try? Activity.request(attributes: ProtectionAttributes(), content: content(.watching, watchingDetail))
            return
        }
        await show(.watching, detail: watchingDetail)
    }

    /// Updates the Live Activity, with a sound and an expanded Dynamic Island when it alerts.
    static func show(_ status: ProtectionStatus, detail: String, alerting: Bool = false) async {
        let alert = alerting ? AlertConfiguration(title: "\(status.title)", body: "\(detail)", sound: .default) : nil
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.update(content(status, detail), alertConfiguration: alert)
        }
    }

    static func end() async {
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private static func content(_ status: ProtectionStatus, _ detail: String) -> ActivityContent<ProtectionAttributes.ContentState> {
        ActivityContent(state: .init(status: status, detail: detail), staleDate: nil)
    }
}
