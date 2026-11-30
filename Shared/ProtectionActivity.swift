import ActivityKit
import Foundation

/// The Live Activity that shows the protection in the Dynamic Island and on the Lock Screen.
nonisolated enum ProtectionActivity {
    static let watchingDetail = "Checking shops and ads as you scroll."

    /// Shows the protection as watching, starting the Live Activity if none is running.
    static func start() async {
        guard Activity<ProtectionAttributes>.activities.contains(where: { $0.activityState == .active }) else {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            _ = try? Activity.request(attributes: ProtectionAttributes(), content: content(.watching, ProtectionStatus.watching.title, watchingDetail))
            return
        }
        await show(.watching, title: ProtectionStatus.watching.title, detail: watchingDetail)
    }

    /// Updates the Live Activity, with a sound and an expanded Dynamic Island when it alerts.
    static func show(_ status: ProtectionStatus, title: String, detail: String, alerting: Bool = false) async {
        let alert = alerting ? AlertConfiguration(title: "\(title)", body: "\(detail)", sound: .default) : nil
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.update(content(status, title, detail), alertConfiguration: alert)
        }
    }

    static func end() async {
        for activity in Activity<ProtectionAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    private static func content(_ status: ProtectionStatus, _ title: String, _ detail: String) -> ActivityContent<ProtectionAttributes.ContentState> {
        ActivityContent(state: .init(status: status, title: title, detail: detail), staleDate: nil)
    }
}
