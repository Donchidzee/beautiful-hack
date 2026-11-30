import ActivityKit
import Foundation

nonisolated struct ProtectionAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        var status: ProtectionStatus
        var detail: String
    }
}
