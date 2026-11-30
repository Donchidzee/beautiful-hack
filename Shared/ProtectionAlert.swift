import Foundation

/// A warning the protection raised.
nonisolated struct ProtectionAlert: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var date = Date.now
    let status: ProtectionStatus
    let title: String
    let detail: String
    let host: String?
}
