import Foundation
import notify
import os
import SwiftData

/// The saved protection settings, shared by the app and the screen reader through the app group.
nonisolated enum ProtectionStore {
    static let appGroup = "group.com.lorenzomatrullo.FarmacoSicuro"

    private static let didChange = "com.lorenzomatrullo.FarmacoSicuro.protectionDidChange"
    private static let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "Store")

    private static let container: ModelContainer = {
        do {
            let configuration = ModelConfiguration(groupContainer: .identifier(appGroup))
            return try ModelContainer(for: ProtectionSettings.self, configurations: configuration)
        } catch {
            fatalError("The protection's store didn't open: \(error)")
        }
    }()

    static var isActive: Bool {
        get { read(\.isActive) ?? false }
        set { update { $0.isActive = newValue } }
    }

    static var hasSeenWelcome: Bool {
        get { read(\.hasSeenWelcome) ?? false }
        set { update { $0.hasSeenWelcome = newValue } }
    }

    static var reporter: Reporter {
        get { read(\.reporter) ?? Reporter() }
        set { update { $0.reporter = newValue } }
    }

    static var threatsFlagged: Int {
        read(\.threatsFlagged) ?? 0
    }

    static func recordThreat() {
        update { $0.threatsFlagged += 1 }
    }

    /// Yields whenever the app or the screen reader changes the settings, in either process.
    static func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            var token: Int32 = 0
            notify_register_dispatch(didChange, &token, .main) { _ in
                continuation.yield()
            }
            let registered = token
            continuation.onTermination = { _ in notify_cancel(registered) }
        }
    }

    /// A fresh context every time, so each process reads what the other just saved.
    private static func read<Value>(_ keyPath: KeyPath<ProtectionSettings, Value>) -> Value? {
        try? ProtectionSettings.current(in: ModelContext(container))[keyPath: keyPath]
    }

    private static func update(_ change: (ProtectionSettings) -> Void) {
        let context = ModelContext(container)
        do {
            change(try ProtectionSettings.current(in: context))
            try context.save()
            notify_post(didChange)
        } catch {
            log.error("Settings not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
