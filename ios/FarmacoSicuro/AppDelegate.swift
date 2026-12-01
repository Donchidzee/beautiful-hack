import SwiftUI
import UserNotifications

/// Opens a threat's AIFA report when the person taps its notification, which the screen reader posts in the app's name.
@Observable
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// The threat whose report a notification asked for.
    var threatToReport: UUID?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        ThreatNotification.register()
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        threatToReport = ThreatNotification.threat(in: response.notification)
    }

    /// Shows the alert even while the app is open, as a Test Alert can be.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
