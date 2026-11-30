import Foundation

/// A threat in the history.
struct ProtectionAlert: Identifiable, Hashable {
    var id = UUID()
    var date = Date.now
    let status: ProtectionStatus
    let title: String
    let shortTitle: String
    let detail: String
    let host: String?

    init(verdict: Verdict, date: Date = .now) {
        self.date = date
        status = ProtectionStatus(verdict) ?? .illegal
        title = verdict.title
        shortTitle = verdict.shortTitle
        detail = verdict.explanation
        host = verdict.host
    }
}
