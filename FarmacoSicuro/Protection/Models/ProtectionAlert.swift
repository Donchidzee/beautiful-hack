import Foundation

/// A threat in the history.
struct ProtectionAlert: Identifiable, Hashable {
    var id = UUID()
    var date = Date.now
    let kind: Verdict.Kind
    let status: ProtectionStatus
    let title: String
    let shortTitle: String
    let detail: String
    let host: String?
    /// The active ingredients on screen, never trade names.
    let medicines: [String]
    let signs: [WarningSign]
    /// A sample or a Test Alert: no real site, so its report never reaches AIFA.
    let isMadeUp: Bool

    init(verdict: Verdict, date: Date = .now, isMadeUp: Bool = false) {
        self.date = date
        self.isMadeUp = isMadeUp
        kind = verdict.kind
        status = ProtectionStatus(verdict) ?? .illegal
        title = verdict.title
        shortTitle = verdict.shortTitle
        detail = verdict.explanation
        host = verdict.host
        medicines = verdict.medicines.map { $0.ingredient.prefix(1).uppercased() + $0.ingredient.dropFirst() }
        signs = verdict.signs
    }
}
