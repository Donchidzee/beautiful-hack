import Foundation

/// What the protection needs to warn in time.
enum ProtectionRequirement: CaseIterable, Identifiable {
    case screen
    case notifications
    case liveActivities

    var id: Self { self }

    var title: String {
        switch self {
        case .screen: "Screen Reading"
        case .notifications: "Notifications"
        case .liveActivities: "Live Activities"
        }
    }

    var symbolName: String {
        switch self {
        case .screen: "iphone"
        case .notifications: "bell.fill"
        case .liveActivities: "rectangle.topthird.inset.filled"
        }
    }
}
