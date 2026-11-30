import CoreVideo
import ImageIO
import Synchronization
import UserNotifications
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

    func read(_ frame: sending CVPixelBuffer, orientation: CGImagePropertyOrientation) async {
        defer {
            schedule.withLock { $0 = Schedule(isReading: false, nextRead: .now + Self.interval) }
        }
        do {
            let text = try await TextRecognizer.read(frame, orientation: orientation)
            guard !text.isEmpty, text != lastText else { return }
            lastText = text
            await report(RulesEngine.shared.check(text))
        } catch {
            log.error("Screen not read: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func report(_ verdict: Verdict) async {
        guard let status = ProtectionStatus(verdict), status.isWarning else {
            if verdict.kind == .authorisedSeller {
                await ProtectionActivity.show(.authorised, title: verdict.title, detail: verdict.explanation)
            }
            return
        }
        guard isNew("\(verdict.host ?? "")|\(status.rawValue)") else { return }
        ProtectionStore.recordThreat()
        await notify(verdict)
        await ProtectionActivity.show(status, title: verdict.title, detail: verdict.explanation, alerting: true)
    }

    private func isNew(_ warning: String) -> Bool {
        let now = ContinuousClock.now
        lastWarnings = lastWarnings.filter { now - $0.value < Self.quietPeriod }
        guard lastWarnings[warning] == nil else { return false }
        lastWarnings[warning] = now
        return true
    }

    private func notify(_ verdict: Verdict) async {
        let content = UNMutableNotificationContent()
        content.title = verdict.title
        content.body = "\(verdict.explanation) \(CareAdvice.text)"
        content.sound = .default
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }
}
