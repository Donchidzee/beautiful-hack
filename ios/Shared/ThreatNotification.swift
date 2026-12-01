import Foundation
import UserNotifications

/// The alerts the screen reader posts: a threat, with a button that opens its AIFA report already filled in,
/// or a quiet note that a seller is on the list.
nonisolated enum ThreatNotification {
    private static let reportAction = "report"
    private static let category = "threat"
    private static let threatKey = "threat"

    /// Registers the Report to AIFA button: the app and the screen reader both do, whichever runs first.
    static func register() {
        let report = UNNotificationAction(identifier: reportAction, title: "Report to AIFA", options: [.foreground])
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: [report], intentIdentifiers: []),
        ])
    }

    /// Breaks through Focus: the person may be about to pay.
    static func post(title: String, body: String, threat: UUID) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = category
        content.userInfo = [threatKey: threat.uuidString]
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: threat.uuidString, content: content, trigger: nil))
    }

    /// Lands quietly in Notification Center, with no sound or banner.
    static func postAuthorised(title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.interruptionLevel = .passive
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    /// The threat a notification is about, if it's one of these.
    static func threat(in notification: UNNotification) -> UUID? {
        (notification.request.content.userInfo[threatKey] as? String).flatMap(UUID.init(uuidString:))
    }
}
