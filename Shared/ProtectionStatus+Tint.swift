import SwiftUI

extension ProtectionStatus {
    var tint: Color {
        switch self {
        case .watching: .accentColor
        case .authorised: .green
        case .unverified: .orange
        case .illegal: .red
        }
    }
}
