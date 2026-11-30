import Foundation
import SwiftData

/// The one saved settings row, shared by the app and the screen reader.
@Model
nonisolated final class ProtectionSettings {
    var isActive = false
    /// Every threat flagged so far: clearing the history doesn't reset it.
    var threatsFlagged = 0
    var hasSeenWelcome = false

    init() {}

    /// The saved row, created the first time it's needed.
    static func current(in context: ModelContext) throws -> ProtectionSettings {
        if let saved = try context.fetch(FetchDescriptor<ProtectionSettings>()).first {
            return saved
        }
        let settings = ProtectionSettings()
        context.insert(settings)
        return settings
    }
}
