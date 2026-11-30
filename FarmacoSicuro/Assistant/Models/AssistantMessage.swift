import Foundation

struct AssistantMessage: Identifiable {
    enum Role {
        case person
        case assistant
    }

    let id = UUID()
    let role: Role
    var text: String
    /// The rules' verdict on a link or an ad in the question, shown above the answer.
    var verdict: Verdict?
}
