import SwiftUI

extension ProtectionStatus {
    var tint: Color {
        switch self {
        case .authorised: .green
        case .illegal: .red
        }
    }
}
