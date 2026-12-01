import Foundation
import Synchronization
import os

/// Reads one frame at a time, at most every second and a half, and reports what the rules find.
actor FrameReader {
    private struct Schedule {
        var isReading = false
        var nextRead = ContinuousClock.now
    }

    private static let interval = Duration.seconds(1.5)
    /// The same warning for the same site isn't repeated within this time.
    private static let quietPeriod = Duration.seconds(60)

    private nonisolated let schedule = Mutex(Schedule())
    private let log = Logger(subsystem: "com.lorenzomatrullo.FarmacoSicuro", category: "ScreenReader")
    private var lastText = ""
    private var lastWarnings: [String: ContinuousClock.Instant] = [:]

    /// Keeps a frame only when no other is being read and the interval has passed: the rest are dropped.
    nonisolated func claimFrame() -> Bool {
        schedule.withLock { schedule in
            guard !schedule.isReading, ContinuousClock.now >= schedule.nextRead else { return false }
            schedule.isReading = true
            return true
        }
    }

    func read(_ frame: Frame) async {
        defer {
            schedule.withLock { $0 = Schedule(isReading: false, nextRead: .now + Self.interval) }
        }
        guard !ProtectionStore.isAppOpen else { return }
        do {
            let text = try await TextRecognizer.read(frame)
            guard !text.isEmpty, text != lastText else { return }
            lastText = text
            // The model reads the context first; the official lists then decide on the seller it found.
            let context = await ContextReader.read(text)
            await report(RulesEngine.shared.check(text, context: context)) {
                Screenshot.jpeg(of: frame)
            }
        } catch {
            log.error("Screen not read: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Saves a threat with a screenshot taken only then, blocks its site and alerts.
    /// A seller on the list gets a quiet note instead.
    private func report(_ verdict: Verdict, screenshot: () -> Data?) async {
        guard let status = ProtectionStatus(verdict), isNew("\(verdict.seller ?? "")|\(status.rawValue)") else { return }
        guard status.isWarning else {
            let body = verdict.seller.map { "\($0) · \(verdict.explanation)" } ?? verdict.explanation
            await ThreatNotification.postAuthorised(title: verdict.title, body: body)
            return
        }
        let threat = SavedThreat(verdict: verdict, screenshot: screenshot())
        let id = threat.id
        ProtectionStore.save(threat)
        SiteBlocker.update()
        await ThreatNotification.post(title: verdict.title, body: "\(verdict.explanation) \(CareAdvice.text)", threat: id)
    }

    private func isNew(_ warning: String) -> Bool {
        let now = ContinuousClock.now
        lastWarnings = lastWarnings.filter { now - $0.value < Self.quietPeriod }
        guard lastWarnings[warning] == nil else { return false }
        lastWarnings[warning] = now
        return true
    }
}
