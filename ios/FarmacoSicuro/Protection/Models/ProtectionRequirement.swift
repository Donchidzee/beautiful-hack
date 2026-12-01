import Foundation

/// What the protection needs to warn in time and block illegal sites.
enum ProtectionRequirement: CaseIterable, Identifiable {
    case screen
    case notifications
    case screenTime

    var id: Self { self }

    var title: String {
        switch self {
        case .screen: "Screen Reading"
        case .notifications: "Notifications"
        case .screenTime: "Screen Time"
        }
    }

    var symbolName: String {
        switch self {
        case .screen: "iphone"
        case .notifications: "bell.fill"
        case .screenTime: "hourglass"
        }
    }
}
