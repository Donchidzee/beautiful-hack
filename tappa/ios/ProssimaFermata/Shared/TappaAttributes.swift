import ActivityKit
import Foundation

/// The Live Activity: which of the four steps the therapy is at and how many days since the European approval.
/// Updated on the phone only (no push server, no account): nobody learns which therapy a person follows.
struct TappaAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var passo: Int
        var giorni: Int
    }
    var principioAttivo: String
    var etichetta: String
}
