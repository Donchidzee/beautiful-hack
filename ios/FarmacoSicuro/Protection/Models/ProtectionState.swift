import SwiftUI

/// What the main screen says, from the protection and the permissions it needs.
enum ProtectionState {
    case off
    case almostReady
    case on
    case simulating

    var title: String {
        switch self {
        case .off: "Not Protected"
        case .almostReady: "Almost Ready"
        case .on: "Protected"
        case .simulating: "Test Coming Up"
        }
    }

    var detail: String {
        switch self {
        case .off: "Turn on protection to check shops and ads in any app before you buy."
        case .almostReady: "Allow notifications and Screen Time, so FarmacoSicuro can warn you and block illegal sites."
        case .on: "Checking shops and ads as you scroll, in any app. If a seller is illegal, you'll know right away."
        case .simulating: "A test alert arrives in 5 seconds. Open another app to see it."
        }
    }

    var tint: Color {
        switch self {
        case .off: .secondary
        case .almostReady: .orange
        case .on, .simulating: .accentColor
        }
    }
}
